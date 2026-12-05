import json
import unittest
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker

ROOT = Path(__file__).resolve().parents[1]
SCHEMAS = ROOT / "schemas" / "hive"


def load_schema(name):
    schema = json.loads((SCHEMAS / name).read_text(encoding="utf-8"))
    Draft202012Validator.check_schema(schema)
    return schema


class HiveContractSchemaTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.registration = Draft202012Validator(
            load_schema("node-registration.schema.json"),
            format_checker=FormatChecker(),
        )
        cls.envelope = Draft202012Validator(
            load_schema("message-envelope.schema.json"),
            format_checker=FormatChecker(),
        )

    def test_valid_node_registration(self):
        request = {
            "protocol_version": "1.0",
            "node_id": "vision-android-test-01",
            "node_type": "mobile_app",
            "application": {
                "application_id": "collective-vision-android",
                "version": "0.1.0",
                "platform": "android",
            },
            "public_key_fingerprint": "A" * 64,
            "capabilities": ["vision.status"],
            "requested_scopes": ["vision.status"],
            "environment": "test",
            "created_at": "2026-12-05T12:00:00Z",
        }
        self.assertEqual(list(self.registration.iter_errors(request)), [])

    def test_registration_rejects_private_key_field(self):
        request = {
            "protocol_version": "1.0",
            "node_id": "vision-android-test-01",
            "node_type": "mobile_app",
            "application": {
                "application_id": "collective-vision-android",
                "version": "0.1.0",
            },
            "public_key_fingerprint": "A" * 64,
            "capabilities": ["vision.status"],
            "requested_scopes": ["vision.status"],
            "environment": "test",
            "created_at": "2026-12-05T12:00:00Z",
            "private_key": "must-never-be-sent",
        }
        self.assertTrue(list(self.registration.iter_errors(request)))

    def test_valid_event_envelope(self):
        message = {
            "protocol_version": "1.0",
            "message_id": "9a9a9a9a-1111-4111-8111-111111111111",
            "message_type": "event",
            "sender_node_id": "vision-android-test-01",
            "recipient_node_id": "hive-gateway-test-01",
            "created_at": "2026-12-05T12:00:00Z",
            "expires_at": "2026-12-05T12:05:00Z",
            "correlation_id": "8b8b8b8b-2222-4222-8222-222222222222",
            "policy_revision": 1,
            "scope": "vision.status",
            "payload_sha256": "B" * 64,
            "signature": "A" * 86 + "==",
            "payload": {
                "schema": "collective.vision.status.v1",
                "data": {"state": "standby"},
            },
        }
        self.assertEqual(list(self.envelope.iter_errors(message)), [])

    def test_envelope_rejects_arbitrary_remote_command(self):
        message = {
            "protocol_version": "1.0",
            "message_id": "9a9a9a9a-1111-4111-8111-111111111111",
            "message_type": "remote_command",
            "sender_node_id": "vision-android-test-01",
            "recipient_node_id": "hive-gateway-test-01",
            "created_at": "2026-12-05T12:00:00Z",
            "expires_at": "2026-12-05T12:05:00Z",
            "correlation_id": "8b8b8b8b-2222-4222-8222-222222222222",
            "policy_revision": 1,
            "scope": "vision.status",
            "payload_sha256": "B" * 64,
            "payload": {"schema": "test.v1", "data": {}},
        }
        self.assertTrue(list(self.envelope.iter_errors(message)))

    def test_ack_requires_acknowledgement_status(self):
        message = {
            "protocol_version": "1.0",
            "message_id": "9a9a9a9a-1111-4111-8111-111111111111",
            "message_type": "ack",
            "sender_node_id": "hive-gateway-test-01",
            "recipient_node_id": "vision-android-test-01",
            "created_at": "2026-12-05T12:00:00Z",
            "expires_at": "2026-12-05T12:05:00Z",
            "correlation_id": "8b8b8b8b-2222-4222-8222-222222222222",
            "policy_revision": 1,
            "scope": "vision.status",
            "payload_sha256": "B" * 64,
            "signature": "A" * 86 + "==",
            "payload": {"schema": "hive.ack.v1", "data": {}},
        }
        self.assertTrue(list(self.envelope.iter_errors(message)))


if __name__ == "__main__":
    unittest.main()
