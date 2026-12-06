"""Optional PostgreSQL integration coverage; CI supplies an ephemeral database."""
import os
import unittest
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from uuid import uuid4

from hive_gateway.identity import generate_keypair, sign_envelope
from hive_gateway.protocol_v1 import HiveProtocolV1Gateway, payload_digest
from hive_gateway.registry import NodeRegistry


DATABASE_URL = os.getenv("HIVE_TEST_DATABASE_URL")


@unittest.skipUnless(DATABASE_URL, "HIVE_TEST_DATABASE_URL is not configured")
class HivePostgresIntegrationTests(unittest.TestCase):
    def setUp(self):
        self.tenant = "pg-" + uuid4().hex
        self.sender_id = "sender-" + uuid4().hex[:12]
        self.recipient_id = "recipient-" + uuid4().hex[:12]
        self.sender_private, sender_public = generate_keypair()
        self.recipient_private, recipient_public = generate_keypair()
        self.registry = NodeRegistry(database=DATABASE_URL)
        self.registry.register(self.sender_id, self.tenant, {"messages"}, sender_public)
        self.registry.register(self.recipient_id, self.tenant, {"messages"}, recipient_public)
        self.registry.approve(self.sender_id)
        self.registry.approve(self.recipient_id)
        self.gateway = HiveProtocolV1Gateway(self.registry, DATABASE_URL)

    def tearDown(self):
        if self.gateway is not None:
            self.gateway.close()
        if self.registry is not None:
            self.registry.close()

    def make_message(self):
        now = datetime.now(timezone.utc)
        payload = {"schema": "collective.message.v1", "data": {"body": "postgres-persistence"}}
        return sign_envelope({
            "protocol_version": "1.0",
            "message_id": str(uuid4()),
            "message_type": "event",
            "sender_node_id": self.sender_id,
            "recipient_node_id": self.recipient_id,
            "created_at": now.isoformat(),
            "expires_at": (now + timedelta(minutes=5)).isoformat(),
            "correlation_id": str(uuid4()),
            "policy_revision": 1,
            "scope": "messages",
            "payload_sha256": payload_digest(payload),
            "payload": payload,
        }, self.sender_private)

    def make_ack(self, message_id):
        return sign_envelope({
            "ack_id": str(uuid4()),
            "message_id": message_id,
            "node_id": self.recipient_id,
            "status": "processed",
            "created_at": datetime.now(timezone.utc).isoformat(),
        }, self.recipient_private)

    def test_messages_acknowledgements_and_registry_survive_reconnect(self):
        message = self.make_message()
        self.gateway.receive(message)
        ack = self.make_ack(message["message_id"])
        self.gateway.acknowledge(ack)
        self.gateway.close()
        self.gateway = None
        self.registry.close()
        self.registry = None

        restored_registry = NodeRegistry(database=DATABASE_URL)
        restored_gateway = HiveProtocolV1Gateway(restored_registry, DATABASE_URL)
        try:
            restored = restored_gateway.db.execute(
                "SELECT status FROM hive_v1_messages WHERE message_id=?",
                (message["message_id"],),
            ).fetchone()
            self.assertEqual(restored["status"], "processed")
            self.assertEqual(restored_registry.require_active(self.recipient_id).node_id, self.recipient_id)
            self.assertTrue(any(
                event["event"] == "ack_processed"
                for event in restored_gateway.audit_events()
                if event["message_id"] == message["message_id"]
            ))
        finally:
            restored_gateway.close()
            restored_registry.close()

    def test_concurrent_duplicate_message_receipt_is_idempotent(self):
        message = self.make_message()
        second_gateway = HiveProtocolV1Gateway(self.registry, DATABASE_URL)
        try:
            with ThreadPoolExecutor(max_workers=2) as pool:
                results = list(pool.map(
                    lambda gateway: gateway.receive(message),
                    (self.gateway, second_gateway),
                ))
            self.assertEqual(sorted(result["duplicate"] for result in results), ["false", "true"])
        finally:
            second_gateway.close()


if __name__ == "__main__":
    unittest.main()
