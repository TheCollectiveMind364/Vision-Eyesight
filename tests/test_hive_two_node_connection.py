"""End-to-end synthetic two-node exchange through the authenticated HTTP API.

All identities, signing keys, bearer tokens, and messages are generated for this
test run. No real application credentials or business data are used.
"""
import unittest
import uuid
from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from hive_gateway.identity import generate_keypair, sign_envelope
from hive_gateway.protocol_v1 import payload_digest
from hive_gateway.service import create_app


class SyntheticTwoNodeConnectionTests(unittest.TestCase):
    def setUp(self):
        self.alpha_private, alpha_public = generate_keypair()
        self.beta_private, beta_public = generate_keypair()
        self.alpha_token = "alpha-test-token-" + ("a" * 40)
        self.beta_token = "beta-test-token-" + ("b" * 40)

        nodes = [
            {
                "node_id": "node-alpha",
                "tenant_id": "tenant-test",
                "capabilities": ["test.ping"],
                "public_key_b64": alpha_public,
            },
            {
                "node_id": "node-beta",
                "tenant_id": "tenant-test",
                "capabilities": ["test.ping"],
                "public_key_b64": beta_public,
            },
        ]
        app = create_app(
            nodes_config=nodes,
            node_tokens={
                "node-alpha": self.alpha_token,
                "node-beta": self.beta_token,
            },
            database=":memory:",
        )
        self.server = TestClient(app)

    def make_signed_ping(self):
        now = datetime.now(timezone.utc)
        payload = {
            "schema": "hive.test.ping.v1",
            "data": {"message": "synthetic two-node connectivity check"},
        }
        envelope = {
            "protocol_version": "1.0",
            "message_id": str(uuid.uuid4()),
            "message_type": "event",
            "sender_node_id": "node-alpha",
            "recipient_node_id": "node-beta",
            "created_at": now.isoformat(),
            "expires_at": (now + timedelta(minutes=2)).isoformat(),
            "correlation_id": str(uuid.uuid4()),
            "policy_revision": 1,
            "scope": "test.ping",
            "payload_sha256": payload_digest(payload),
            "payload": payload,
        }
        return sign_envelope(envelope, self.alpha_private)

    def test_alpha_sends_and_beta_reads_only_its_inbox(self):
        envelope = self.make_signed_ping()

        sent = self.server.post(
            "/v1/messages",
            json={"envelope": envelope},
            headers={"Authorization": "Bearer " + self.alpha_token},
        )
        self.assertEqual(sent.status_code, 200, sent.text)
        self.assertEqual(sent.json()["status"], "received")

        beta_inbox = self.server.get(
            "/v1/nodes/node-beta/inbox",
            headers={"Authorization": "Bearer " + self.beta_token},
        )
        self.assertEqual(beta_inbox.status_code, 200, beta_inbox.text)
        messages = beta_inbox.json()["messages"]
        self.assertEqual(len(messages), 1)
        self.assertEqual(
            messages[0]["envelope"]["message_id"],
            envelope["message_id"],
        )
        self.assertEqual(
            messages[0]["envelope"]["sender_node_id"],
            "node-alpha",
        )

        # The sender cannot impersonate the recipient to read its inbox.
        denied = self.server.get(
            "/v1/nodes/node-beta/inbox",
            headers={"Authorization": "Bearer " + self.alpha_token},
        )
        self.assertEqual(denied.status_code, 401)

    def test_duplicate_submission_is_idempotent(self):
        envelope = self.make_signed_ping()
        headers = {"Authorization": "Bearer " + self.alpha_token}

        first = self.server.post(
            "/v1/messages", json={"envelope": envelope}, headers=headers
        )
        second = self.server.post(
            "/v1/messages", json={"envelope": envelope}, headers=headers
        )

        self.assertEqual(first.status_code, 200, first.text)
        self.assertEqual(second.status_code, 200, second.text)
        self.assertEqual(second.json()["duplicate"], "true")

        inbox = self.server.get(
            "/v1/nodes/node-beta/inbox",
            headers={"Authorization": "Bearer " + self.beta_token},
        )
        self.assertEqual(inbox.status_code, 200, inbox.text)
        self.assertEqual(len(inbox.json()["messages"]), 1)

    def test_recipient_token_cannot_submit_as_sender(self):
        envelope = self.make_signed_ping()
        response = self.server.post(
            "/v1/messages",
            json={"envelope": envelope},
            headers={"Authorization": "Bearer " + self.beta_token},
        )
        self.assertEqual(response.status_code, 401)


if __name__ == "__main__":
    unittest.main()
