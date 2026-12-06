"""HTTP transport tests use generated keys and synthetic in-memory data only."""
import json
import os
import unittest
import uuid
from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from hive_gateway.identity import generate_keypair, sign_envelope
from hive_gateway.protocol_v1 import payload_digest


class HiveTransportTests(unittest.TestCase):
    def setUp(self):
        self.alpha_private, alpha_public = generate_keypair()
        self.beta_private, beta_public = generate_keypair()
        self.tokens = {"node-alpha": "a" * 48, "node-beta": "b" * 48}
        from hive_gateway.service import create_app
        nodes = [
            {"node_id": "node-alpha", "tenant_id": "tenant-test", "capabilities": ["test.ping"], "public_key_b64": alpha_public},
            {"node_id": "node-beta", "tenant_id": "tenant-test", "capabilities": ["test.ping"], "public_key_b64": beta_public},
        ]
        self.client = TestClient(create_app(nodes_config=nodes, node_tokens=self.tokens, database=":memory:"))
        self.assertIsNone(self.client.app.state.runtime_error, repr(self.client.app.state.runtime_error))

    def envelope(self):
        now = datetime.now(timezone.utc)
        payload = {"schema": "hive.test.ping.v1", "data": {"message": "synthetic ping"}}
        base = {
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
        return sign_envelope(base, self.alpha_private)

    def test_signed_ping_and_authenticated_inbox(self):
        response = self.client.post(
            "/v1/messages", json={"envelope": self.envelope()},
            headers={"Authorization": "Bearer " + self.tokens["node-alpha"]},
        )
        self.assertEqual(response.status_code, 200, response.text)
        inbox = self.client.get(
            "/v1/nodes/node-beta/inbox",
            headers={"Authorization": "Bearer " + self.tokens["node-beta"]},
        )
        self.assertEqual(inbox.status_code, 200, inbox.text)
        self.assertEqual(len(inbox.json()["messages"]), 1)

    def test_missing_or_wrong_token_is_rejected(self):
        envelope = self.envelope()
        self.assertEqual(self.client.post("/v1/messages", json={"envelope": envelope}).status_code, 401)
        self.assertEqual(self.client.get(
            "/v1/nodes/node-beta/inbox",
            headers={"Authorization": "Bearer " + self.tokens["node-alpha"]},
        ).status_code, 401)

    def test_malformed_sender_identity_is_rejected_without_server_error(self):
        response = self.client.post(
            "/v1/messages",
            json={"envelope": {"sender_node_id": ["not", "a", "node-id"]}},
            headers={"Authorization": "Bearer " + self.tokens["node-alpha"]},
        )
        self.assertEqual(response.status_code, 401)

    def test_unprovisioned_service_fails_closed(self):
        from hive_gateway.service import create_app
        client = TestClient(create_app(nodes_config=[], node_tokens={}, database=":memory:"))
        response = client.post("/v1/messages", json={"envelope": self.envelope()},
                               headers={"Authorization": "Bearer " + self.tokens["node-alpha"]})
        self.assertEqual(response.status_code, 503)


if __name__ == "__main__":
    unittest.main()
