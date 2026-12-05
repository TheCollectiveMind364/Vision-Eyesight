"""Tests for the fail-closed Render staging entrypoint."""
import unittest
from fastapi.testclient import TestClient

from hive_gateway.service import app


class HiveServiceTests(unittest.TestCase):
    def test_health_response_is_minimal(self):
        response = TestClient(app).get("/healthz")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"status": "ok", "service": "collective-hive-staging"})

    def test_health_and_transport_routes_are_exposed_without_admin_routes(self):
        paths = {route.path for route in app.routes}
        self.assertEqual(paths, {"/healthz", "/v1/messages", "/v1/nodes/{node_id}/inbox"})

    def test_transport_fails_closed_without_provisioned_nodes(self):
        response = TestClient(app).post("/v1/messages", json={"envelope": {}})
        self.assertEqual(response.status_code, 503)


if __name__ == "__main__":
    unittest.main()
