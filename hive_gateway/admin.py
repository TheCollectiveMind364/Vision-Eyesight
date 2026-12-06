"""Atomic, audited transfer of a tenant's primary administrator role."""
from datetime import datetime, timezone
import json


def transfer_primary_admin(registry, current_admin_id: str, target_admin_id: str):
    if not target_admin_id or target_admin_id == current_admin_id:
        raise ValueError("a different target node is required")
    with registry._lock:
        if getattr(registry, "db", None) is None:
            current = registry.get(current_admin_id)
            target = registry.get(target_admin_id)
            if current.tenant_id != target.tenant_id:
                raise LookupError("node not found")
            if current.role != "primary_admin" or current.status != "active":
                raise PermissionError("current primary admin is no longer active")
            if target.role != "secondary" or target.status != "active":
                raise ValueError("target must be an active secondary node")
            current.role, target.role = "secondary", "primary_admin"
            registry._record_audit(
                "admin_role_transferred_out", current, actor=current_admin_id,
                old_role="primary_admin", new_role="secondary",
                counterpart_node_id=target_admin_id,
            )
            registry._record_audit(
                "admin_role_transferred_in", target, actor=current_admin_id,
                old_role="secondary", new_role="primary_admin",
                counterpart_node_id=current_admin_id,
            )
            return current, target

        db = registry.db
        now = datetime.now(timezone.utc).isoformat()
        db.execute("BEGIN IMMEDIATE")
        try:
            current_row = db.execute("SELECT * FROM hive_v1_nodes WHERE node_id=?", (current_admin_id,)).fetchone()
            target_row = db.execute("SELECT * FROM hive_v1_nodes WHERE node_id=?", (target_admin_id,)).fetchone()
            if current_row is None or target_row is None or current_row["tenant_id"] != target_row["tenant_id"]:
                raise LookupError("node not found")
            if current_row["role"] != "primary_admin" or current_row["status"] != "active":
                raise PermissionError("current primary admin is no longer active")
            if target_row["role"] != "secondary" or target_row["status"] != "active":
                raise ValueError("target must be an active secondary node")

            first = db.execute(
                "UPDATE hive_v1_nodes SET role='secondary' WHERE node_id=? AND role='primary_admin' AND status='active'",
                (current_admin_id,),
            )
            if first.rowcount != 1:
                raise PermissionError("current primary admin changed during transfer")
            second = db.execute(
                "UPDATE hive_v1_nodes SET role='primary_admin' WHERE node_id=? AND role='secondary' AND status='active'",
                (target_admin_id,),
            )
            if second.rowcount != 1:
                raise ValueError("target node changed during transfer")

            audit_rows = [
                ("admin_role_transferred_out", current_admin_id, "primary_admin", "secondary",
                 current_row["key_fingerprint"], target_admin_id),
                ("admin_role_transferred_in", target_admin_id, "secondary", "primary_admin",
                 target_row["key_fingerprint"], current_admin_id),
            ]
            for event, node_id, old_role, new_role, fingerprint, counterpart in audit_rows:
                detail = {
                    "node_id": node_id, "tenant_id": current_row["tenant_id"],
                    "old_role": old_role, "new_role": new_role,
                    "key_fingerprint": fingerprint, "counterpart_node_id": counterpart,
                }
                db.execute(
                    "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
                    (event, None, current_admin_id, json.dumps(detail, sort_keys=True), now),
                )
            db.commit()
        except Exception:
            db.rollback()
            raise

        current = registry._cache_row(db.execute("SELECT * FROM hive_v1_nodes WHERE node_id=?", (current_admin_id,)).fetchone())
        target = registry._cache_row(db.execute("SELECT * FROM hive_v1_nodes WHERE node_id=?", (target_admin_id,)).fetchone())
        return current, target
