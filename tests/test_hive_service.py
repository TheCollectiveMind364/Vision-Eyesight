"""Tests for the fail-closed Render staging entrypoint and node administration."""
import unittest
import sqlite3
from concurrent.futures import ThreadPoolExecutor
from threading import Event
from pathlib import Path
from tempfile import TemporaryDirectory

from fastapi.testclient import TestClient

from datetime import datetime, timedelta, timezone
from uuid import uuid4

from hive_gateway.identity import generate_keypair, sign_envelope
from hive_gateway.protocol_v1 import payload_digest
from hive_gateway.registry import NodeRegistry
from hive_gateway.service import app, create_app


class HiveServiceTests(unittest.TestCase):
    def test_health_response_is_minimal(self):
        response = TestClient(app).get("/healthz")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"status": "ok", "service": "collective-hive-staging"})

    def test_expected_transport_and_admin_routes_are_exposed(self):
        paths = {route.path for route in app.routes}
        self.assertEqual(
            paths,
            {
                "/healthz",
                "/v1/messages",
                "/v1/nodes/{node_id}/inbox",
                "/v1/nodes/{node_id}/heartbeat",
                "/v1/nodes/{node_id}/acks",
                "/v1/admin/nodes",
                "/v1/admin/nodes/{node_id}/approve",
                "/v1/admin/nodes/{node_id}/revoke",
            },
        )

    def test_transport_fails_closed_without_provisioned_nodes(self):
        response = TestClient(app).post("/v1/messages", json={"envelope": {}})
        self.assertEqual(response.status_code, 503)

    def setUp(self):
        admin_private, admin_public = generate_keypair()
        secondary_private, secondary_public = generate_keypair()
        self.admin_token = "A" * 48
        self.secondary_token = "B" * 48
        self.admin_private = admin_private
        self.secondary_private = secondary_private
        self.client = TestClient(
            create_app(
                nodes_config=[
                    {
                        "node_id": "iphone-primary",
                        "tenant_id": "collective-test",
                        "capabilities": ["messages", "node_status"],
                        "public_key_b64": admin_public,
                        "role": "primary_admin",
                    },
                    {
                        "node_id": "android-secondary",
                        "tenant_id": "collective-test",
                        "capabilities": ["messages", "node_status"],
                        "public_key_b64": secondary_public,
                        "role": "secondary",
                    },
                ],
                node_tokens={
                    "iphone-primary": self.admin_token,
                    "android-secondary": self.secondary_token,
                },
                database=":memory:",
            )
        )

    def test_primary_admin_approves_and_revokes_pending_secondary_node(self):
        admin_private, admin_public = generate_keypair()
        secondary_private, secondary_public = generate_keypair()
        tokens = {
            "admin-approval": "A" * 48,
            "pending-secondary": "S" * 48,
        }
        client = TestClient(create_app(
            nodes_config=[
                {
                    "node_id": "admin-approval",
                    "tenant_id": "approval-tenant",
                    "capabilities": ["messages", "node_status"],
                    "public_key_b64": admin_public,
                    "role": "primary_admin",
                },
                {
                    "node_id": "pending-secondary",
                    "tenant_id": "approval-tenant",
                    "capabilities": ["messages", "node_status"],
                    "public_key_b64": secondary_public,
                    "role": "secondary",
                    "approval_required": True,
                },
            ],
            node_tokens=tokens,
            database=":memory:",
        ))
        admin_headers = {
            "Authorization": f"Bearer {tokens['admin-approval']}",
            "X-Hive-Node-ID": "admin-approval",
        }
        pending_heartbeat = client.post(
            "/v1/nodes/pending-secondary/heartbeat",
            headers={"Authorization": f"Bearer {tokens['pending-secondary']}"},
        )
        self.assertEqual(pending_heartbeat.status_code, 403)

        approved = client.post("/v1/admin/nodes/pending-secondary/approve", headers=admin_headers)
        self.assertEqual(approved.status_code, 200)
        self.assertEqual(approved.json()["status"], "active")
        self.assertTrue(approved.json()["approved_at"])

        active_heartbeat = client.post(
            "/v1/nodes/pending-secondary/heartbeat",
            headers={"Authorization": f"Bearer {tokens['pending-secondary']}"},
        )
        self.assertEqual(active_heartbeat.status_code, 200)

        revoked = client.post("/v1/admin/nodes/pending-secondary/revoke", headers=admin_headers)
        self.assertEqual(revoked.status_code, 200)
        self.assertEqual(revoked.json()["status"], "revoked")
        revoked_heartbeat = client.post(
            "/v1/nodes/pending-secondary/heartbeat",
            headers={"Authorization": f"Bearer {tokens['pending-secondary']}"},
        )
        self.assertEqual(revoked_heartbeat.status_code, 403)

    def test_node_approval_and_revocation_are_audited_with_admin_actor(self):
        _, admin_public = generate_keypair()
        _, secondary_public = generate_keypair()
        tokens = {"audit-admin": "A" * 48, "audit-node": "S" * 48}
        config = [
            {
                "node_id": "audit-admin",
                "tenant_id": "audit-tenant",
                "capabilities": ["messages"],
                "public_key_b64": admin_public,
                "role": "primary_admin",
            },
            {
                "node_id": "audit-node",
                "tenant_id": "audit-tenant",
                "capabilities": ["messages"],
                "public_key_b64": secondary_public,
                "role": "secondary",
                "approval_required": True,
            },
        ]
        with TemporaryDirectory() as directory:
            database = Path(directory) / "audit.sqlite3"
            client = TestClient(create_app(
                nodes_config=config,
                node_tokens=tokens,
                database=database,
            ))
            headers = {
                "Authorization": f"Bearer {tokens['audit-admin']}",
                "X-Hive-Node-ID": "audit-admin",
            }
            self.assertEqual(
                client.post("/v1/admin/nodes/audit-node/approve", headers=headers).status_code,
                200,
            )
            self.assertEqual(
                client.post("/v1/admin/nodes/audit-node/revoke", headers=headers).status_code,
                200,
            )
            registry = NodeRegistry(database=database)
            rows = registry.db.execute(
                "SELECT event,actor,detail FROM hive_v1_audit "
                "WHERE event IN ('node_registered','node_approved','node_revoked') "
                "AND detail LIKE '%\\"node_id\\": \\"audit-node\\"%' "
                "ORDER BY id"
            ).fetchall()
            events = [
                (row["event"], row["actor"], row["detail"])
                for row in rows
                if '"node_id": "audit-node"' in row["detail"]
            ]
            registry.close()
        self.assertEqual(
            [(event, actor) for event, actor, _ in events],
            [
                ("node_registered", "system"),
                ("node_approved", "audit-admin"),
                ("node_revoked", "audit-admin"),
            ],
        )
        self.assertTrue(all('"node_id": "audit-node"' in detail for _, _, detail in events[2:]))

    def test_stale_heartbeat_cannot_restore_a_concurrently_revoked_node(self):
        _, public_key = generate_keypair()
        with TemporaryDirectory() as directory:
            database = Path(directory) / "concurrent-revocation.sqlite3"
            first = NodeRegistry(database=database)
            first.register("race-node", "race-tenant", ["messages"], public_key, "secondary")
            first.approve("race-node")
            second = NodeRegistry(database=database)

            heartbeat_reached_write = Event()
            allow_heartbeat_write = Event()
            original_persist = first._persist

            def pause_heartbeat_after_active_check(node, *, event=None, actor="system"):
                if event is None:
                    heartbeat_reached_write.set()
                    if not allow_heartbeat_write.wait(timeout=5):
                        raise TimeoutError("test did not release heartbeat")
                return original_persist(node, event=event, actor=actor)

            first._persist = pause_heartbeat_after_active_check
            try:
                with ThreadPoolExecutor(max_workers=1) as pool:
                    heartbeat = pool.submit(first.record_heartbeat, "race-node")
                    self.assertTrue(heartbeat_reached_write.wait(timeout=5))
                    second.revoke("race-node", actor="race-admin")
                    allow_heartbeat_write.set()
                    with self.assertRaises(PermissionError):
                        heartbeat.result(timeout=5)

                self.assertEqual(second.get("race-node").status, "revoked")
            finally:
                allow_heartbeat_write.set()
                first.close()
                second.close()

    def test_node_state_and_audit_event_roll_back_together(self):
        _, public_key = generate_keypair()
        with TemporaryDirectory() as directory:
            database = Path(directory) / "atomic-audit.sqlite3"
            registry = NodeRegistry(database=database)
            registry.register(
                "atomic-node",
                "atomic-tenant",
                ["messages"],
                public_key,
                "secondary",
            )
            registry.db.execute(
                "CREATE TRIGGER reject_node_approval_audit "
                "BEFORE INSERT ON hive_v1_audit "
                "WHEN NEW.event='node_approved' "
                "BEGIN SELECT RAISE(ABORT, 'simulated audit write failure'); END"
            )
            registry.db.commit()
            cached_node = registry.get("atomic-node")
            with self.assertRaises(sqlite3.IntegrityError):
                registry.approve("atomic-node", actor="atomic-admin")
            # The same object already handed to in-process callers must remain
            # pending when the database transaction and audit write roll back.
            self.assertEqual(cached_node.status, "pending")
            registry.close()

            reopened = NodeRegistry(database=database)
            self.assertEqual(reopened.get("atomic-node").status, "pending")
            reopened.db.execute("DROP TRIGGER reject_node_approval_audit")
            reopened.db.commit()
            approved = reopened.approve("atomic-node", actor="atomic-admin")
            self.assertEqual(approved.status, "active")
            audit = reopened.db.execute(
                "SELECT event,actor FROM hive_v1_audit WHERE event='node_approved'"
            ).fetchone()
            self.assertEqual((audit["event"], audit["actor"]), ("node_approved", "atomic-admin"))
            reopened.close()

    def test_primary_admin_must_be_bootstrapped_active_out_of_band(self):
        _, public_key = generate_keypair()
        client = TestClient(create_app(
            nodes_config=[{
                "node_id": "unbootstrapped-admin",
                "tenant_id": "approval-tenant",
                "capabilities": ["messages"],
                "public_key_b64": public_key,
                "role": "primary_admin",
                "approval_required": True,
            }],
            node_tokens={"unbootstrapped-admin": "A" * 48},
            database=":memory:",
        ))
        response = client.post(
            "/v1/nodes/unbootstrapped-admin/heartbeat",
            headers={"Authorization": f"Bearer {'A' * 48}"},
        )
        self.assertEqual(response.status_code, 503)

    def test_primary_admin_cannot_approve_or_revoke_across_tenants(self):
        _, admin_public = generate_keypair()
        _, target_public = generate_keypair()
        tokens = {"tenant-admin": "A" * 48, "foreign-node": "F" * 48}
        client = TestClient(create_app(
            nodes_config=[
                {
                    "node_id": "tenant-admin",
                    "tenant_id": "tenant-one",
                    "capabilities": ["messages"],
                    "public_key_b64": admin_public,
                    "role": "primary_admin",
                },
                {
                    "node_id": "foreign-node",
                    "tenant_id": "tenant-two",
                    "capabilities": ["messages"],
                    "public_key_b64": target_public,
                    "role": "secondary",
                    "approval_required": True,
                },
            ],
            node_tokens=tokens,
            database=":memory:",
        ))
        headers = {
            "Authorization": f"Bearer {tokens['tenant-admin']}",
            "X-Hive-Node-ID": "tenant-admin",
        }
        approved = client.post("/v1/admin/nodes/foreign-node/approve", headers=headers)
        revoked = client.post("/v1/admin/nodes/foreign-node/revoke", headers=headers)
        self.assertEqual(approved.status_code, 404)
        self.assertEqual(revoked.status_code, 404)

    def test_secondary_cannot_approve_or_revoke_nodes(self):
        secondary_headers = {
            "Authorization": f"Bearer {self.secondary_token}",
            "X-Hive-Node-ID": "android-secondary",
        }
        approve = self.client.post(
            "/v1/admin/nodes/android-secondary/approve",
            headers=secondary_headers,
        )
        revoke = self.client.post(
            "/v1/admin/nodes/android-secondary/revoke",
            headers=secondary_headers,
        )
        self.assertEqual(approve.status_code, 403)
        self.assertEqual(revoke.status_code, 403)

    def test_signed_ack_route_requires_known_message(self):
        ack = sign_envelope({
            "ack_id": str(uuid4()),
            "message_id": str(uuid4()),
            "node_id": "android-secondary",
            "status": "received",
            "created_at": datetime.now(timezone.utc).isoformat(),
        }, self.secondary_private)
        response = self.client.post(
            "/v1/nodes/android-secondary/acks",
            headers={"Authorization": f"Bearer {self.secondary_token}"},
            json={"envelope": ack},
        )
        self.assertEqual(response.status_code, 422)
        self.assertIn("unknown message", response.json()["detail"])

    def test_authenticated_inbox_supports_bounded_cursor_pagination(self):
        for body in ("first", "second"):
            payload = {"schema": "collective.message.v1", "data": {"body": body}}
            now = datetime.now(timezone.utc)
            envelope = sign_envelope({
                "protocol_version": "1.0",
                "message_id": str(uuid4()),
                "message_type": "event",
                "sender_node_id": "iphone-primary",
                "recipient_node_id": "android-secondary",
                "created_at": now.isoformat(),
                "expires_at": (now + timedelta(minutes=5)).isoformat(),
                "correlation_id": str(uuid4()),
                "policy_revision": 1,
                "scope": "messages",
                "payload_sha256": payload_digest(payload),
                "payload": payload,
            }, self.admin_private)
            sent = self.client.post(
                "/v1/messages",
                headers={"Authorization": f"Bearer {self.admin_token}"},
                json={"envelope": envelope},
            )
            self.assertEqual(sent.status_code, 200)

        headers = {"Authorization": f"Bearer {self.secondary_token}"}
        first = self.client.get("/v1/nodes/android-secondary/inbox?limit=1", headers=headers)
        self.assertEqual(first.status_code, 200)
        self.assertEqual(len(first.json()["messages"]), 1)
        cursor = first.json()["next_cursor"]
        self.assertTrue(cursor)

        second = self.client.get(
            "/v1/nodes/android-secondary/inbox?limit=1&cursor=" + cursor,
            headers=headers,
        )
        self.assertEqual(second.status_code, 200)
        self.assertEqual(len(second.json()["messages"]), 1)
        self.assertIsNone(second.json()["next_cursor"])
        self.assertNotEqual(
            first.json()["messages"][0]["envelope"]["message_id"],
            second.json()["messages"][0]["envelope"]["message_id"],
        )

    def test_revoked_node_stays_revoked_after_service_restart(self):
        private_key, public_key = generate_keypair()
        config = [{
            "node_id": "persist-node",
            "tenant_id": "persist-tenant",
            "capabilities": ["messages"],
            "public_key_b64": public_key,
            "role": "secondary",
        }]
        tokens = {"persist-node": "P" * 48}
        with TemporaryDirectory() as directory:
            database = Path(directory) / "hive.sqlite3"
            first_client = TestClient(create_app(
                nodes_config=config, node_tokens=tokens, database=database
            ))
            first_response = first_client.post(
                "/v1/nodes/persist-node/heartbeat",
                headers={"Authorization": f"Bearer {tokens['persist-node']}"},
            )
            self.assertEqual(first_response.status_code, 200)

            registry = NodeRegistry(database=database)
            registry.revoke("persist-node")
            registry.close()

            restarted_client = TestClient(create_app(
                nodes_config=config, node_tokens=tokens, database=database
            ))
            restarted_response = restarted_client.post(
                "/v1/nodes/persist-node/heartbeat",
                headers={"Authorization": f"Bearer {tokens['persist-node']}"},
            )
            self.assertEqual(restarted_response.status_code, 403)

    def test_secondary_can_send_authenticated_heartbeat(self):
        response = self.client.post(
            "/v1/nodes/android-secondary/heartbeat",
            headers={"Authorization": f"Bearer {self.secondary_token}"},
        )
        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(body["node_id"], "android-secondary")
        self.assertEqual(body["role"], "secondary")
        self.assertEqual(body["status"], "active")
        self.assertTrue(body["last_seen_at"])

    def test_primary_admin_can_list_only_sanitized_tenant_node_status(self):
        self.client.post(
            "/v1/nodes/android-secondary/heartbeat",
            headers={"Authorization": f"Bearer {self.secondary_token}"},
        )
        response = self.client.get(
            "/v1/admin/nodes",
            headers={
                "Authorization": f"Bearer {self.admin_token}",
                "X-Hive-Node-ID": "iphone-primary",
            },
        )
        self.assertEqual(response.status_code, 200)
        nodes = response.json()["nodes"]
        self.assertEqual([node["node_id"] for node in nodes], ["android-secondary", "iphone-primary"])
        secondary = nodes[0]
        self.assertEqual(secondary["role"], "secondary")
        self.assertTrue(secondary["last_seen_at"])
        self.assertNotIn("public_key_b64", secondary)
        self.assertNotIn("bearer_token", secondary)

    def test_secondary_cannot_access_admin_node_list(self):
        response = self.client.get(
            "/v1/admin/nodes",
            headers={
                "Authorization": f"Bearer {self.secondary_token}",
                "X-Hive-Node-ID": "android-secondary",
            },
        )
        self.assertEqual(response.status_code, 403)

    def test_invalid_role_configuration_fails_closed(self):
        _, public_key = generate_keypair()
        invalid_client = TestClient(
            create_app(
                nodes_config=[
                    {
                        "node_id": "untrusted",
                        "tenant_id": "collective-test",
                        "capabilities": ["messages"],
                        "public_key_b64": public_key,
                        "role": "admin",
                    }
                ],
                node_tokens={"untrusted": "C" * 48},
                database=":memory:",
            )
        )
        response = invalid_client.post(
            "/v1/nodes/untrusted/heartbeat",
            headers={"Authorization": f"Bearer {'C' * 48}"},
        )
        self.assertEqual(response.status_code, 503)


if __name__ == "__main__":
    unittest.main()
