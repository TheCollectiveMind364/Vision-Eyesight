"""End-to-end in-process Hive v1 node-to-node connection test.

Uses generated Ed25519 identities and synthetic payloads only. No sockets,
external services, production credentials, or application data are used.
"""
import unittest
from datetime import datetime, timedelta, timezone
from uuid import uuid4

from hive_gateway.identity import generate_keypair, sign_envelope
from hive_gateway.protocol_v1 import HiveProtocolV1Gateway, ProtocolError, payload_digest
from hive_gateway.registry import NodeRegistry


class HiveTwoNodeConnectionTests(unittest.TestCase):
    def setUp(self):
        self.registry = NodeRegistry()
        self.keys = {}
        for node_id, tenant in (
            ("node-alpha", "hive-test-tenant"),
            ("node-beta", "hive-test-tenant"),
            ("node-isolated", "other-test-tenant"),
        ):
            private_key, public_key = generate_keypair()
            self.keys[node_id] = private_key
            self.registry.register(
                node_id, tenant, {"hive.test.ping", "hive.test.ack"}, public_key
            )
            self.registry.approve(node_id)
        self.gateway = HiveProtocolV1Gateway(self.registry)

    def tearDown(self):
        self.gateway.close()

    def make_message(self, sender, recipient, message_type="event", acknowledgement=None):
        now = datetime.now(timezone.utc)
        payload = {
            "schema": "collective.hive.connection-test.v1",
            "data": {"kind": "ping" if message_type == "event" else "ack"},
        }
        envelope = {
            "protocol_version": "1.0",
            "message_id": str(uuid4()),
            "message_type": message_type,
            "sender_node_id": sender,
            "recipient_node_id": recipient,
            "created_at": now.isoformat(),
            "expires_at": (now + timedelta(minutes=5)).isoformat(),
            "correlation_id": str(uuid4()),
            "policy_revision": 1,
            "scope": "hive.test.ping" if message_type == "event" else "hive.test.ack",
            "payload_sha256": payload_digest(payload),
            "payload": payload,
        }
        if acknowledgement is not None:
            envelope["acknowledgement"] = acknowledgement
        return sign_envelope(envelope, self.keys[sender])

    def test_alpha_to_beta_signed_ping_and_beta_ack_round_trip(self):
        ping = self.make_message("node-alpha", "node-beta")
        sent = self.gateway.receive(ping)
        self.assertEqual(sent["status"], "received")
        self.assertEqual(sent["duplicate"], "false")

        inbox = self.gateway.pending_for("node-beta")
        self.assertEqual(len(inbox), 1)
        self.assertEqual(inbox[0]["envelope"]["message_id"], ping["message_id"])
        self.assertEqual(inbox[0]["envelope"]["sender_node_id"], "node-alpha")

        ack = self.make_message(
            "node-beta",
            "node-alpha",
            message_type="ack",
            acknowledgement={
                "status": "received",
                "recorded_at": datetime.now(timezone.utc).isoformat(),
            },
        )
        ack_result = self.gateway.receive(ack)
        self.assertEqual(ack_result["status"], "received")
        self.assertEqual(ack_result["duplicate"], "false")

        alpha_inbox = self.gateway.pending_for("node-alpha")
        self.assertEqual(len(alpha_inbox), 1)
        self.assertEqual(alpha_inbox[0]["envelope"]["message_type"], "ack")
        self.assertEqual(
            alpha_inbox[0]["envelope"]["acknowledgement"]["status"], "received"
        )

        audit = self.gateway.audit_events()
        self.assertEqual(
            sum(1 for event in audit if event["event"] == "received"), 2
        )

    def test_retransmitted_ping_is_idempotent(self):
        ping = self.make_message("node-alpha", "node-beta")
        self.gateway.receive(ping)
        duplicate = self.gateway.receive(ping)
        self.assertEqual(duplicate["duplicate"], "true")
        self.assertEqual(len(self.gateway.pending_for("node-beta")), 1)

    def test_cross_tenant_connection_is_denied(self):
        ping = self.make_message("node-alpha", "node-isolated")
        with self.assertRaises(ProtocolError):
            self.gateway.receive(ping)
        self.assertEqual(self.gateway.pending_for("node-isolated"), [])

    def test_message_signed_by_wrong_node_is_denied(self):
        ping = self.make_message("node-alpha", "node-beta")
        forged = sign_envelope(
            {key: value for key, value in ping.items() if key != "signature"},
            self.keys["node-beta"],
        )
        with self.assertRaises(Exception):
            self.gateway.receive(forged)
        self.assertEqual(self.gateway.pending_for("node-beta"), [])


if __name__ == "__main__":
    unittest.main()
