"""Durability checks for Hive device identity, roles, and audit history."""
import os
import tempfile
import unittest

from hive_gateway.identity import generate_keypair
from hive_gateway.registry import NodeRegistry
from hive_gateway.admin import transfer_primary_admin


class HiveRegistryPersistenceTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.database = os.path.join(self.temp.name, "hive.sqlite3")
        _, self.admin_public = generate_keypair()
        _, self.secondary_public = generate_keypair()

    def tearDown(self):
        self.temp.cleanup()

    def provision(self, registry):
        registry.register("iphone-primary", "collective", ["messages"], self.admin_public, "primary_admin")
        registry.register("android-secondary", "collective", ["messages"], self.secondary_public, "secondary")
        registry.approve("iphone-primary")
        registry.approve("android-secondary")

    def test_nodes_approvals_and_audit_survive_registry_restart(self):
        first = NodeRegistry(self.database)
        self.provision(first)
        first.revoke("android-secondary", actor="iphone-primary")
        first.db.close()

        restarted = NodeRegistry(self.database)
        admin = restarted.require_active("iphone-primary")
        revoked = restarted.get("android-secondary")
        self.assertEqual(admin.role, "primary_admin")
        self.assertEqual(revoked.status, "revoked")
        events = restarted.db.execute(
            "SELECT event,actor FROM hive_v1_audit ORDER BY id"
        ).fetchall()
        self.assertEqual(
            [(row["event"], row["actor"]) for row in events],
            [
                ("node_registered", "system"),
                ("node_registered", "system"),
                ("node_approved", "system"),
                ("node_approved", "system"),
                ("node_revoked", "iphone-primary"),
            ],
        )
        restarted.db.close()

    def test_admin_transfer_and_both_audit_records_are_durable(self):
        first = NodeRegistry(self.database)
        self.provision(first)
        old_admin, new_admin = transfer_primary_admin(
            first, "iphone-primary", "android-secondary"
        )
        self.assertEqual((old_admin.role, new_admin.role), ("secondary", "primary_admin"))
        first.db.close()

        restarted = NodeRegistry(self.database)
        self.assertEqual(restarted.get("iphone-primary").role, "secondary")
        self.assertEqual(restarted.get("android-secondary").role, "primary_admin")
        events = restarted.db.execute(
            "SELECT event,actor,detail FROM hive_v1_audit WHERE event LIKE 'admin_role_transferred_%' ORDER BY id"
        ).fetchall()
        self.assertEqual([row["event"] for row in events], [
            "admin_role_transferred_out", "admin_role_transferred_in"
        ])
        self.assertTrue(all(row["actor"] == "iphone-primary" for row in events))
        restarted.db.close()


if __name__ == "__main__":
    unittest.main()
