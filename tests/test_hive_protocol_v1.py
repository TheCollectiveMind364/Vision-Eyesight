import json
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from tempfile import TemporaryDirectory
from datetime import datetime, timedelta, timezone
from uuid import uuid4

from hive_gateway.identity import canonical_message, generate_keypair, sign_envelope, verify_envelope
from hive_gateway.protocol_v1 import HiveProtocolV1Gateway, ProtocolError, payload_digest
from hive_gateway.registry import NodeRegistry


class HiveProtocolV1Tests(unittest.TestCase):
    def setUp(self):
        self.registry = NodeRegistry()
        self.private = {}
        for node_id, tenant in (("android-demo", "tenant-a"), ("ios-demo", "tenant-a"), ("other-demo", "tenant-b")):
            private_key, public_key = generate_keypair()
            self.private[node_id] = private_key
            self.registry.register(node_id, tenant, {"vision.status", "inventory.event"}, public_key)
            self.registry.approve(node_id)
        self.gateway = HiveProtocolV1Gateway(self.registry)

    def tearDown(self):
        self.gateway.close()

    def make_envelope(self, **changes):
        now = datetime.now(timezone.utc)
        payload = {"schema": "collective.vision.status.v1", "data": {"state": "standby"}}
        envelope = {
            "protocol_version": "1.0",
            "message_id": str(uuid4()),
            "message_type": "event",
            "sender_node_id": "android-demo",
            "recipient_node_id": "ios-demo",
            "created_at": now.isoformat(),
            "expires_at": (now + timedelta(minutes=5)).isoformat(),
            "correlation_id": str(uuid4()),
            "policy_revision": 1,
            "scope": "vision.status",
            "payload_sha256": payload_digest(payload),
            "payload": payload,
        }
        envelope.update(changes)
        return sign_envelope(envelope, self.private[envelope["sender_node_id"]])

    def make_ack(self, message_id, status="received", node_id="ios-demo", private_key=None):
        ack = {
            "ack_id": str(uuid4()),
            "message_id": message_id,
            "node_id": node_id,
            "status": status,
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        return sign_envelope(ack, private_key or self.private[node_id])

    def test_signed_recipient_ack_is_idempotent_and_tracks_processing(self):
        message = self.make_envelope()
        self.gateway.receive(message)
        received = self.make_ack(message["message_id"])
        self.assertEqual(self.gateway.acknowledge(received)["status"], "received")
        self.assertEqual(self.gateway.acknowledge(received)["duplicate"], "true")
        self.assertEqual(self.gateway.pending_for("ios-demo"), [])
        processed = self.make_ack(message["message_id"], status="processed")
        self.assertEqual(self.gateway.acknowledge(processed)["status"], "processed")
        self.assertEqual(self.gateway.audit_events()[-1]["event"], "ack_processed")

    def test_only_recipient_can_acknowledge_message(self):
        message = self.make_envelope()
        self.gateway.receive(message)
        ack = self.make_ack(message["message_id"], node_id="android-demo")
        with self.assertRaises(ProtocolError):
            self.gateway.acknowledge(ack)

    def test_malformed_acknowledgement_fields_are_rejected_as_protocol_errors(self):
        malformed = {
            "ack_id": "ack-1",
            "message_id": "message-1",
            "node_id": [],
            "status": [],
            "created_at": "2026-12-06T00:00:00+00:00",
            "signature": "not-a-signature",
        }
        with self.assertRaises(ProtocolError):
            self.gateway.acknowledge(malformed)

    def test_acknowledgement_signature_is_required(self):
        message = self.make_envelope()
        self.gateway.receive(message)
        ack = self.make_ack(message["message_id"])
        ack["status"] = "processed"
        with self.assertRaises(ProtocolError):
            self.gateway.acknowledge(ack)

    def test_concurrent_duplicate_delivery_and_acknowledgement_are_atomic(self):
        message = self.make_envelope()
        with TemporaryDirectory() as directory:
            database = Path(directory) / "hive.sqlite3"
            first = HiveProtocolV1Gateway(self.registry, database)
            second = HiveProtocolV1Gateway(self.registry, database)
            try:
                with ThreadPoolExecutor(max_workers=2) as pool:
                    results = list(pool.map(lambda gateway: gateway.receive(message), (first, second)))
                self.assertEqual(sorted(result["duplicate"] for result in results), ["false", "true"])

                ack = self.make_ack(message["message_id"])
                with ThreadPoolExecutor(max_workers=2) as pool:
                    results = list(pool.map(lambda gateway: gateway.acknowledge(ack), (first, second)))
                self.assertEqual(sorted(result["duplicate"] for result in results), ["false", "true"])
            finally:
                first.close()
                second.close()

    def test_inbox_pages_are_bounded_and_cursor_continues_without_duplicates(self):
        messages = [self.make_envelope() for _ in range(3)]
        for message in messages:
            self.gateway.receive(message)

        first = self.gateway.pending_page_for("ios-demo", limit=2)
        self.assertEqual(len(first["messages"]), 2)
        self.assertIsNotNone(first["next_cursor"])

        second = self.gateway.pending_page_for("ios-demo", limit=2, cursor=first["next_cursor"])
        self.assertEqual(len(second["messages"]), 1)
        self.assertIsNone(second["next_cursor"])
        first_ids = {item["envelope"]["message_id"] for item in first["messages"]}
        second_ids = {item["envelope"]["message_id"] for item in second["messages"]}
        self.assertTrue(first_ids.isdisjoint(second_ids))
        self.assertEqual(len(first_ids | second_ids), 3)

    def test_inbox_page_rejects_invalid_limits_and_cursors(self):
        with self.assertRaises(ProtocolError):
            self.gateway.pending_page_for("ios-demo", limit=0)
        with self.assertRaises(ProtocolError):
            self.gateway.pending_page_for("ios-demo", cursor="not-a-valid-cursor")

    def test_sqlite_registry_persists_approval_revocation_and_heartbeat(self):
        with TemporaryDirectory() as directory:
            database = Path(directory) / "registry.sqlite3"
            private_key, public_key = generate_keypair()
            first = NodeRegistry(database=database)
            node = first.register(
                "persistent-node",
                "tenant-persist",
                {"messages", "node_status"},
                public_key,
                "secondary",
            )
            self.assertEqual(node.status, "pending")
            first.approve(node.node_id)
            first.record_heartbeat(node.node_id)
            heartbeat_at = node.last_seen_at
            first.revoke(node.node_id)
            revoked_at = node.revoked_at
            first.close()

            restored = NodeRegistry(database=database)
            restored_node = restored.get("persistent-node")
            self.assertEqual(restored_node.status, "revoked")
            self.assertEqual(restored_node.last_seen_at, heartbeat_at)
            self.assertEqual(restored_node.revoked_at, revoked_at)
            same_config = restored.register(
                "persistent-node",
                "tenant-persist",
                {"messages", "node_status"},
                public_key,
                "secondary",
            )
            self.assertEqual(same_config.status, "revoked")
            with self.assertRaises(ValueError):
                restored.approve("persistent-node")
            with self.assertRaises(PermissionError):
                restored.require_active("persistent-node")
            restored.close()

    def test_live_registry_refreshes_revocation_from_shared_database(self):
        with TemporaryDirectory() as directory:
            database = Path(directory) / "shared-registry.sqlite3"
            _, public_key = generate_keypair()
            first = NodeRegistry(database=database)
            second = NodeRegistry(database=database)
            node = first.register("shared-node", "shared-tenant", {"messages"}, public_key)
            first.approve(node.node_id)
            self.assertEqual(node.status, "active")

            second.revoke(node.node_id)

            with self.assertRaises(PermissionError):
                first.require_active(node.node_id)
            self.assertEqual(node.status, "revoked")
            first.close()
            second.close()

    def test_same_gateway_connection_serializes_concurrent_receipt_and_ack(self):
        message = self.make_envelope()
        with ThreadPoolExecutor(max_workers=2) as pool:
            received = list(pool.map(self.gateway.receive, (message, message)))
        self.assertEqual(sorted(item["duplicate"] for item in received), ["false", "true"])

        ack = self.make_ack(message["message_id"])
        with ThreadPoolExecutor(max_workers=2) as pool:
            acknowledgements = list(pool.map(self.gateway.acknowledge, (ack, ack)))
        self.assertEqual(
            sorted(item["duplicate"] for item in acknowledgements),
            ["false", "true"],
        )

    def test_schema_migrations_are_versioned_and_idempotent(self):
        with TemporaryDirectory() as directory:
            database = Path(directory) / "migrations.sqlite3"
            registry = NodeRegistry(database=database)
            versions = registry.db.execute(
                "SELECT version,name FROM hive_schema_migrations"
            ).fetchall()
            self.assertEqual([(row["version"], row["name"]) for row in versions], [
                (1, "initial_hive_protocol_and_registry")
            ])
            gateway = HiveProtocolV1Gateway(registry, database)
            versions_after_gateway_init = gateway.db.execute(
                "SELECT version FROM hive_schema_migrations"
            ).fetchall()
            self.assertEqual([row["version"] for row in versions_after_gateway_init], [1])
            gateway.close()
            registry.close()

    def test_text_message_payload_hash_matches_mobile_clients(self):
        payload = {
            "schema": "collective.message.text.v1",
            "data": {"body": "hello"},
        }
        self.assertEqual(
            payload_digest(payload),
            "5a238e9404c6309387140d4ebf7914dc129d77982dd46366c130baca6557805e",
        )

    def test_cross_platform_acknowledgement_signing_fixture(self):
        fixture_path = Path(__file__).resolve().parents[1] / "schemas" / "hive" / "acknowledgement-signing-fixture.json"
        fixture = json.loads(fixture_path.read_text(encoding="utf-8"))
        acknowledgement = dict(fixture["acknowledgement"])
        acknowledgement["signature"] = fixture["signature_base64"]

        self.assertEqual(canonical_message(acknowledgement).decode("utf-8"), fixture["canonical_json"])
        self.assertTrue(verify_envelope(acknowledgement, fixture["public_key_base64"]))

        tampered = dict(acknowledgement)
        tampered["status"] = "rejected"
        self.assertFalse(verify_envelope(tampered, fixture["public_key_base64"]))

    def test_signed_schema_conformant_event_is_received(self):
        message = self.make_envelope()
        self.assertEqual(self.gateway.receive(message)["status"], "received")
        self.assertEqual(len(self.gateway.pending_for("ios-demo")), 1)

    def test_duplicate_message_is_idempotent(self):
        message = self.make_envelope()
        self.gateway.receive(message)
        self.assertEqual(self.gateway.receive(message)["duplicate"], "true")

    def test_same_id_with_changed_content_is_rejected(self):
        message = self.make_envelope()
        self.gateway.receive(message)
        changed = dict(message)
        changed["payload"] = {"schema": "collective.vision.status.v1", "data": {"state": "active"}}
        changed["payload_sha256"] = payload_digest(changed["payload"])
        changed = sign_envelope({k:v for k,v in changed.items() if k != "signature"}, self.private["android-demo"])
        with self.assertRaises(ProtocolError):
            self.gateway.receive(changed)

    def test_payload_hash_mismatch_is_rejected(self):
        message = self.make_envelope()
        message["payload"]["data"]["state"] = "tampered"
        message = sign_envelope({k:v for k,v in message.items() if k != "signature"}, self.private["android-demo"])
        with self.assertRaises(ProtocolError):
            self.gateway.receive(message)

    def test_cross_tenant_route_is_rejected(self):
        with self.assertRaises(ProtocolError):
            self.gateway.receive(self.make_envelope(recipient_node_id="other-demo"))

    def test_unauthorized_scope_is_rejected(self):
        with self.assertRaises(ProtocolError):
            self.gateway.receive(self.make_envelope(scope="admin.execute"))

    def test_expired_message_is_rejected(self):
        old = datetime.now(timezone.utc) - timedelta(minutes=10)
        with self.assertRaises(ProtocolError):
            self.gateway.receive(self.make_envelope(
                created_at=old.isoformat(),
                expires_at=(old + timedelta(minutes=1)).isoformat(),
            ))

    def test_policy_revision_mismatch_is_rejected(self):
        with self.assertRaises(ProtocolError):
            self.gateway.receive(self.make_envelope(policy_revision=2))

    def test_revoked_sender_is_rejected(self):
        self.registry.revoke("android-demo")
        with self.assertRaises(ProtocolError):
            self.gateway.receive(self.make_envelope())

    def test_oversized_envelope_is_rejected(self):
        gateway = HiveProtocolV1Gateway(self.registry, max_envelope_bytes=1024)
        try:
            payload = {"schema":"test.v1","data":{"value":"x"*2000}}
            with self.assertRaises(ProtocolError):
                gateway.receive(self.make_envelope(payload=payload, payload_sha256=payload_digest(payload)))
        finally:
            gateway.close()


    def test_register_does_not_reuse_deleted_node_from_stale_cache(self):
        with TemporaryDirectory() as directory:
            database = Path(directory) / "deleted-registration.sqlite3"
            _, public_key = generate_keypair()
            writer = NodeRegistry(database=database)
            original = writer.register(
                "reused-node", "reused-tenant", {"messages"}, public_key
            )
            writer.approve("reused-node")

            reader = NodeRegistry(database=database)
            cached = reader.require_active("reused-node")
            self.assertEqual(cached.status, "active")

            writer.db.execute(
                "DELETE FROM hive_v1_nodes WHERE node_id=?", ("reused-node",)
            )
            writer.db.commit()

            replacement = reader.register(
                "reused-node", "reused-tenant", {"messages"}, public_key
            )
            self.assertIsNot(replacement, cached)
            self.assertEqual(replacement.status, "pending")
            self.assertEqual(reader.get("reused-node").status, "pending")

            reader.close()
            writer.close()

    def test_database_missing_node_never_falls_back_to_stale_registry_cache(self):
        with TemporaryDirectory() as directory:
            database = Path(directory) / "authoritative-registry.sqlite3"
            _, public_key = generate_keypair()
            writer = NodeRegistry(database=database)
            writer.register("deleted-node", "deleted-tenant", {"messages"}, public_key)
            writer.approve("deleted-node")

            reader = NodeRegistry(database=database)
            cached = reader.require_active("deleted-node")
            self.assertEqual(cached.status, "active")

            writer.db.execute("DELETE FROM hive_v1_nodes WHERE node_id=?", ("deleted-node",))
            writer.db.commit()

            with self.assertRaisesRegex(ValueError, "unknown node"):
                reader.get("deleted-node")
            with self.assertRaisesRegex(ValueError, "unknown node"):
                reader.require_active("deleted-node")
            self.assertNotIn("deleted-node", reader._nodes)

            reader.close()
            writer.close()


if __name__ == "__main__":
    unittest.main()
