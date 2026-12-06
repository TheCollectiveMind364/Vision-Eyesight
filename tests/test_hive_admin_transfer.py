"""Security and persistence tests for primary-admin role transfer."""
import unittest
from fastapi.testclient import TestClient
from hive_gateway.identity import generate_keypair
from hive_gateway.registry import NodeRegistry
from hive_gateway.service import create_app


class HiveAdminTransferTests(unittest.TestCase):
    def setUp(self):
        _, admin_public = generate_keypair()
        _, secondary_public = generate_keypair()
        _, foreign_public = generate_keypair()
        self.tokens = {"iphone-primary": "A" * 48, "android-secondary": "B" * 48, "foreign-node": "C" * 48}
        self.client = TestClient(create_app(
            nodes_config=[
                {"node_id": "iphone-primary", "tenant_id": "collective", "capabilities": ["messages"], "public_key_b64": admin_public, "role": "primary_admin"},
                {"node_id": "android-secondary", "tenant_id": "collective", "capabilities": ["messages"], "public_key_b64": secondary_public, "role": "secondary"},
                {"node_id": "foreign-node", "tenant_id": "other-tenant", "capabilities": ["messages"], "public_key_b64": foreign_public, "role": "secondary"},
            ],
            node_tokens=self.tokens,
            database=":memory:",
        ))

    def headers(self, node_id):
        return {"Authorization": "Bearer " + self.tokens[node_id], "X-Hive-Node-ID": node_id}

    def test_primary_admin_can_transfer_role_and_audit_both_sides(self):
        response = self.client.post("/v1/admin/transfer", headers=self.headers("iphone-primary"), json={"target_node_id": "android-secondary"})
        self.assertEqual(response.status_code, 200, response.text)
        self.assertEqual(response.json()["new_admin"]["node_id"], "android-secondary")
        # Verify authorization changes through the same live registry.
        successor = self.client.get("/v1/admin/nodes", headers=self.headers("android-secondary"))
        former = self.client.get("/v1/admin/nodes", headers=self.headers("iphone-primary"))
        self.assertEqual(successor.status_code, 200)
        self.assertEqual(former.status_code, 403)

        events = self.client.app.state.registry.audit_events
        transfers = [event for event in events if event["event"].startswith("admin_role_transferred_")]
        self.assertEqual(
            [(event["event"], event["actor"]) for event in transfers],
            [("admin_role_transferred_out", "iphone-primary"), ("admin_role_transferred_in", "iphone-primary")],
        )

    def test_secondary_cannot_transfer_admin_authority(self):
        response = self.client.post("/v1/admin/transfer", headers=self.headers("android-secondary"), json={"target_node_id": "iphone-primary"})
        self.assertEqual(response.status_code, 403)

    def test_transfer_rejects_foreign_tenant_and_self_transfer(self):
        foreign = self.client.post("/v1/admin/transfer", headers=self.headers("iphone-primary"), json={"target_node_id": "foreign-node"})
        self.assertEqual(foreign.status_code, 404)
        self_response = self.client.post("/v1/admin/transfer", headers=self.headers("iphone-primary"), json={"target_node_id": "iphone-primary"})
        self.assertEqual(self_response.status_code, 409)


if __name__ == "__main__":
    unittest.main()
