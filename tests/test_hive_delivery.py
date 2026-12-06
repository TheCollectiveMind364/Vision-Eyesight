import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

from hive_gateway.delivery import DeliveryError, DurableDeliveryQueue


class DurableDeliveryQueueTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.path = Path(self.temp.name) / "outbox.sqlite"
        self.queue = DurableDeliveryQueue(
            self.path, max_attempts=3, base_retry_seconds=2,
            max_retry_seconds=10, lease_seconds=5,
        )
        self.now = datetime(2026, 1, 1, tzinfo=timezone.utc)
        self.envelope = {
            "message_id": "offline-node-001", "recipient_node_id": "ios-node",
            "expires_at": (self.now + timedelta(hours=1)).isoformat(),
            "payload": {"synthetic": True, "state": "hello"},
        }

    def tearDown(self):
        self.queue.close()
        self.temp.cleanup()

    def test_enqueue_is_idempotent_and_conflicts_on_changed_content(self):
        self.assertEqual(self.queue.enqueue(self.envelope, now=self.now)["duplicate"], "false")
        self.assertEqual(self.queue.enqueue(self.envelope, now=self.now)["duplicate"], "true")
        changed = {**self.envelope, "payload": {"state": "tampered"}}
        with self.assertRaises(DeliveryError):
            self.queue.enqueue(changed, now=self.now)


    def test_legacy_recipient_is_supported_by_explicit_adapter(self):
        legacy = {**self.envelope, "recipient": self.envelope["recipient_node_id"]}
        legacy.pop("recipient_node_id")
        self.assertEqual(self.queue.enqueue(legacy, now=self.now)["status"], "queued")
        claimed = self.queue.claim_due(now=self.now)
        self.assertEqual(claimed["recipient_node_id"], "ios-node")

    def test_conflicting_canonical_and_legacy_recipients_are_rejected(self):
        conflicting = {**self.envelope, "recipient": "different-node"}
        with self.assertRaises(DeliveryError):
            self.queue.enqueue(conflicting, now=self.now)

    def test_failed_delivery_retries_with_backoff_then_dead_letters(self):
        self.queue.enqueue(self.envelope, now=self.now)

        def offline(_recipient, _envelope):
            raise ConnectionError("node offline")

        first = self.queue.deliver_once(offline, now=self.now)
        self.assertEqual(first["status"], "queued")
        self.assertIsNone(self.queue.claim_due(now=self.now + timedelta(seconds=1)))
        second = self.queue.deliver_once(offline, now=self.now + timedelta(seconds=2))
        self.assertEqual(second["status"], "queued")
        third = self.queue.deliver_once(offline, now=self.now + timedelta(seconds=6))
        self.assertEqual(third["status"], "dead_letter")
        self.assertEqual(self.queue.get("offline-node-001")["attempts"], 3)

    def test_successful_transport_marks_delivered(self):
        self.queue.enqueue(self.envelope, now=self.now)
        sent = []
        result = self.queue.deliver_once(
            lambda recipient, envelope: sent.append((recipient, envelope["message_id"])),
            now=self.now,
        )
        self.assertEqual(result["status"], "delivered")
        self.assertEqual(sent, [("ios-node", "offline-node-001")])
        self.assertEqual(self.queue.get("offline-node-001")["status"], "delivered")

    def test_queue_survives_restart(self):
        self.queue.enqueue(self.envelope, now=self.now)
        self.queue.close()
        self.queue = DurableDeliveryQueue(self.path, max_attempts=3, lease_seconds=5)
        self.assertEqual(self.queue.get("offline-node-001")["status"], "queued")

    def test_expired_message_is_not_delivered(self):
        expired = {**self.envelope, "expires_at": (self.now - timedelta(seconds=1)).isoformat()}
        self.queue.enqueue(expired, now=self.now - timedelta(minutes=1))
        self.assertIsNone(self.queue.claim_due(now=self.now))
        self.assertEqual(self.queue.get("offline-node-001")["status"], "expired")

    def test_expired_worker_lease_can_be_reclaimed(self):
        self.queue.enqueue(self.envelope, now=self.now)
        first = self.queue.claim_due(now=self.now)
        self.assertEqual(first["attempts"], 1)
        second = self.queue.claim_due(now=self.now + timedelta(seconds=6))
        self.assertEqual(second["attempts"], 2)


if __name__ == "__main__":
    unittest.main()
