"""Tests for the intentionally minimal Render staging entrypoint."""
import unittest

from hive_gateway.service import app, healthz


class HiveServiceTests(unittest.TestCase):
    def test_health_response_is_minimal(self):
        self.assertEqual(
            healthz(),
            {"status": "ok", "service": "collective-hive-staging"},
        )

    def test_only_health_route_is_exposed(self):
        paths = {route.path for route in app.routes}
        self.assertEqual(paths, {"/healthz"})


if __name__ == "__main__":
    unittest.main()
