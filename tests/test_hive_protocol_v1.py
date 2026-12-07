import unittest
from datetime import datetime, timedelta, timezone
from uuid import uuid4

from hive_gateway.identity import generate_keypair, sign_envelope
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

    def make_acknowledgement(self, original, status="processed", *, signing_node="ios-demo"):
        now = datetime.now(timezone.utc)
        payload = {
            "schema": "collective.hive.acknowledgement.v1",
            "data": {"message_id": original["message_id"]},
        }
        envelope = {
            "protocol_version": "1.0",
            "message_id": str(uuid4()),
            "message_type": "ack",
            "sender_node_id": original["recipient_node_id"],
            "recipient_node_id": original["sender_node_id"],
            "created_at": now.isoformat(),
            "expires_at": (now + timedelta(minutes=5)).isoformat(),
            "correlation_id": original["message_id"],
            "policy_revision": 1,
            "scope": original["scope"],
            "payload_sha256": payload_digest(payload),
            "payload": payload,
            "acknowledgement": {"status": status, "recorded_at": now.isoformat()},
        }
        return sign_envelope(envelope, self.private[signing_node])

    def test_signed_acknowledgement_updates_original_and_is_idempotent(self):
        original = self.make_envelope()
        self.gateway.receive(original)
        acknowledgement = self.make_acknowledgement(original)
        first = self.gateway.acknowledge(acknowledgement)
        second = self.gateway.acknowledge(acknowledgement)
        self.assertEqual(first, {
            "ack_id": acknowledgement["message_id"],
            "message_id": original["message_id"],
            "status": "processed",
            "duplicate": "false",
        })
        self.assertEqual(second["duplicate"], "true")
        self.assertEqual(self.gateway.pending_for("ios-demo"), [])
        stored = self.gateway.db.execute(
            "SELECT status FROM hive_v1_messages WHERE message_id=?",
            (original["message_id"],),
        ).fetchone()
        self.assertEqual(stored["status"], "processed")

    def test_acknowledgement_rejects_wrong_signing_identity(self):
        original = self.make_envelope()
        self.gateway.receive(original)
        invalid = self.make_acknowledgement(original, signing_node="android-demo")
        with self.assertRaises(ProtocolError):
            self.gateway.acknowledge(invalid)

    def test_acknowledgement_must_reference_message_delivered_to_signer(self):
        original = self.make_envelope()
        self.gateway.receive(original)
        invalid = self.make_acknowledgement(original)
        invalid["correlation_id"] = str(uuid4())
        invalid["payload"]["data"]["message_id"] = invalid["correlation_id"]
        invalid["payload_sha256"] = payload_digest(invalid["payload"])
        invalid = sign_envelope(
            {key: value for key, value in invalid.items() if key != "signature"},
            self.private["ios-demo"],
        )
        with self.assertRaises(ProtocolError):
            self.gateway.acknowledge(invalid)

    def test_oversized_envelope_is_rejected(self):
        gateway = HiveProtocolV1Gateway(self.registry, max_envelope_bytes=1024)
        try:
            payload = {"schema":"test.v1","data":{"value":"x"*2000}}
            with self.assertRaises(ProtocolError):
                gateway.receive(self.make_envelope(payload=payload, payload_sha256=payload_digest(payload)))
        finally:
            gateway.close()


if __name__ == "__main__":
    unittest.main()
