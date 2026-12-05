import unittest
from datetime import datetime, timedelta, timezone
from hive_gateway import GatewayError, HiveGateway, NodeRegistry

class HiveGatewayTests(unittest.TestCase):
    def setUp(self):
        self.registry = NodeRegistry()
        for node_id, tenant in (("android-demo", "tenant-a"), ("ios-demo", "tenant-a"), ("other-tenant", "tenant-b")):
            self.registry.register(node_id, tenant, {"status.read", "status.publish"})
            self.registry.approve(node_id)
        self.gateway = HiveGateway(self.registry)

    def tearDown(self):
        self.gateway.close()

    def envelope(self, **changes):
        now = datetime.now(timezone.utc)
        result = {"message_id": "demo-message-001", "protocol_version": "1.0", "sender": "android-demo", "recipient": "ios-demo", "message_type": "event", "created_at": now.isoformat(), "expires_at": (now + timedelta(minutes=5)).isoformat(), "scope": "status.publish", "payload": {"state": "online", "synthetic": True}}
        result.update(changes)
        return result

    def test_two_synthetic_nodes_exchange_event(self):
        self.assertEqual(self.gateway.receive(self.envelope())["status"], "received")
        self.assertEqual(len(self.gateway.pending_for("ios-demo")), 1)

    def test_duplicate_is_idempotent(self):
        envelope = self.envelope()
        self.gateway.receive(envelope)
        self.assertEqual(self.gateway.receive(envelope)["duplicate"], "true")
        self.assertEqual(len(self.gateway.pending_for("ios-demo")), 1)

    def test_replay_with_changed_content_rejected(self):
        self.gateway.receive(self.envelope())
        with self.assertRaises(GatewayError):
            self.gateway.receive(self.envelope(payload={"state": "offline"}))

    def test_cross_tenant_route_rejected(self):
        with self.assertRaises(GatewayError):
            self.gateway.receive(self.envelope(recipient="other-tenant"))

    def test_revoked_sender_rejected(self):
        self.registry.revoke("android-demo")
        with self.assertRaises(GatewayError):
            self.gateway.receive(self.envelope())

    def test_expired_message_rejected(self):
        old = datetime.now(timezone.utc) - timedelta(minutes=10)
        with self.assertRaises(GatewayError):
            self.gateway.receive(self.envelope(created_at=old.isoformat(), expires_at=(old + timedelta(minutes=1)).isoformat()))

    def test_arbitrary_remote_command_rejected(self):
        with self.assertRaises(GatewayError):
            self.gateway.receive(self.envelope(message_type="remote_shell"))

    def test_only_recipient_can_acknowledge(self):
        self.gateway.receive(self.envelope())
        with self.assertRaises(GatewayError):
            self.gateway.acknowledge("demo-message-001", "processed", "android-demo")
        self.assertEqual(self.gateway.acknowledge("demo-message-001", "accepted", "ios-demo")["status"], "accepted")

    def test_audit_records_receipt(self):
        self.gateway.receive(self.envelope())
        self.assertTrue(any(item["event"] == "received" for item in self.gateway.audit_events()))

if __name__ == "__main__":
    unittest.main()
