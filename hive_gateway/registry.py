"""SQLite-backed node registry with explicit approval and pinned Ed25519 identities.

The same SQLite connection is shared with the Hive message gateway so node state,
role changes, and audit events use one durable transaction boundary.
"""
import base64
import hashlib
import json
import sqlite3
import threading
from dataclasses import dataclass, field
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterable


@dataclass
class Node:
    node_id: str
    tenant_id: str
    capabilities: frozenset[str] = field(default_factory=frozenset)
    public_key_b64: str = ""
    key_fingerprint: str = ""
    role: str = "secondary"
    status: str = "pending"
    approved_at: str | None = None
    revoked_at: str | None = None
    last_seen_at: str | None = None


class NodeRegistry:
    """Durable registry; pass the same database path used by the message gateway."""

    VALID_ROLES = frozenset({"primary_admin", "secondary"})

    def __init__(self, database: str | Path = ":memory:"):
        self._lock = threading.RLock()
        self.db = sqlite3.connect(str(database), check_same_thread=False, timeout=30)
        self.db.row_factory = sqlite3.Row
        self.db.execute("PRAGMA foreign_keys = ON")
        self.db.execute("PRAGMA busy_timeout = 30000")
        self.db.execute("""CREATE TABLE IF NOT EXISTS hive_v1_nodes (
            node_id TEXT PRIMARY KEY,
            tenant_id TEXT NOT NULL,
            capabilities_json TEXT NOT NULL,
            public_key_b64 TEXT NOT NULL,
            key_fingerprint TEXT NOT NULL,
            role TEXT NOT NULL CHECK(role IN ('primary_admin','secondary')),
            status TEXT NOT NULL CHECK(status IN ('pending','active','revoked')),
            approved_at TEXT,
            revoked_at TEXT,
            last_seen_at TEXT
        )""")
        self.db.execute("""CREATE UNIQUE INDEX IF NOT EXISTS
            hive_v1_one_primary_admin_per_tenant
            ON hive_v1_nodes(tenant_id) WHERE role='primary_admin'""")
        self.db.execute("""CREATE TABLE IF NOT EXISTS hive_v1_audit (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            event TEXT NOT NULL,
            message_id TEXT,
            actor TEXT,
            detail TEXT NOT NULL,
            at TEXT NOT NULL
        )""")
        self.db.commit()
        self.audit_events: list[dict] = []

    @staticmethod
    def _cache_row(row: sqlite3.Row | None) -> Node:
        if row is None:
            raise ValueError("unknown node")
        return Node(
            node_id=row["node_id"],
            tenant_id=row["tenant_id"],
            capabilities=frozenset(json.loads(row["capabilities_json"])),
            public_key_b64=row["public_key_b64"],
            key_fingerprint=row["key_fingerprint"],
            role=row["role"],
            status=row["status"],
            approved_at=row["approved_at"],
            revoked_at=row["revoked_at"],
            last_seen_at=row["last_seen_at"],
        )

    def _record_audit(self, event: str, node: Node, *, actor: str = "system", **detail):
        at = datetime.now(timezone.utc).isoformat()
        audit_detail = {
            "node_id": node.node_id,
            "tenant_id": node.tenant_id,
            "role": node.role,
            "status": node.status,
            "key_fingerprint": node.key_fingerprint,
            **detail,
        }
        self.db.execute(
            "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
            (event, None, actor, json.dumps(audit_detail, sort_keys=True), at),
        )
        self.db.commit()
        self.audit_events.append({
            "event": event, "actor": actor, "at": at, "detail": audit_detail,
        })

    def register(
        self,
        node_id: str,
        tenant_id: str,
        capabilities: Iterable[str] = (),
        public_key_b64: str = "",
        role: str = "secondary",
    ) -> Node:
        if not isinstance(node_id, str) or not node_id.strip():
            raise ValueError("node_id is required")
        if not isinstance(tenant_id, str) or not tenant_id.strip():
            raise ValueError("tenant_id is required")
        if role not in self.VALID_ROLES:
            raise ValueError("node role must be primary_admin or secondary")
        try:
            raw_key = base64.b64decode(public_key_b64, validate=True)
        except (ValueError, TypeError) as exc:
            raise ValueError("a valid Ed25519 public key is required") from exc
        if len(raw_key) != 32:
            raise ValueError("Ed25519 public keys must be 32 bytes")
        capability_set = frozenset(capabilities)
        if any(not isinstance(item, str) or not item.strip() for item in capability_set):
            raise ValueError("node capabilities must be non-empty strings")
        node = Node(
            node_id=node_id,
            tenant_id=tenant_id,
            capabilities=capability_set,
            public_key_b64=public_key_b64,
            key_fingerprint=hashlib.sha256(raw_key).hexdigest(),
            role=role,
        )
        with self._lock:
            try:
                self.db.execute(
                    """INSERT INTO hive_v1_nodes
                    (node_id,tenant_id,capabilities_json,public_key_b64,key_fingerprint,role,status)
                    VALUES(?,?,?,?,?,?,?)""",
                    (node.node_id, node.tenant_id,
                     json.dumps(sorted(capability_set)), node.public_key_b64,
                     node.key_fingerprint, node.role, node.status),
                )
                self.db.commit()
            except sqlite3.IntegrityError as exc:
                self.db.rollback()
                if self.db.execute(
                    "SELECT 1 FROM hive_v1_nodes WHERE tenant_id=? AND role='primary_admin'",
                    (tenant_id,),
                ).fetchone():
                    raise ValueError("tenant already has a primary admin node") from exc
                raise ValueError("node already exists") from exc
            self._record_audit("node_registered", node)
        return node

    def approve(self, node_id: str, *, actor: str = "system") -> Node:
        with self._lock:
            node = self.get(node_id)
            if node.status == "revoked":
                raise ValueError("revoked nodes cannot be re-approved")
            if node.status != "active":
                node.status = "active"
                node.approved_at = datetime.now(timezone.utc).isoformat()
                self.db.execute(
                    "UPDATE hive_v1_nodes SET status='active',approved_at=? WHERE node_id=?",
                    (node.approved_at, node_id),
                )
                self.db.commit()
                self._record_audit("node_approved", node, actor=actor)
            return node

    def revoke(self, node_id: str, *, actor: str = "system") -> Node:
        with self._lock:
            node = self.get(node_id)
            if node.status != "revoked":
                node.status = "revoked"
                node.revoked_at = datetime.now(timezone.utc).isoformat()
                self.db.execute(
                    "UPDATE hive_v1_nodes SET status='revoked',revoked_at=? WHERE node_id=?",
                    (node.revoked_at, node_id),
                )
                self.db.commit()
                self._record_audit("node_revoked", node, actor=actor)
            return node

    def record_heartbeat(self, node_id: str) -> Node:
        with self._lock:
            node = self.require_active(node_id)
            node.last_seen_at = datetime.now(timezone.utc).isoformat()
            self.db.execute(
                "UPDATE hive_v1_nodes SET last_seen_at=? WHERE node_id=?",
                (node.last_seen_at, node_id),
            )
            self.db.commit()
            return node

    def list_for_tenant(self, tenant_id: str) -> list[Node]:
        with self._lock:
            rows = self.db.execute(
                "SELECT * FROM hive_v1_nodes WHERE tenant_id=? ORDER BY node_id",
                (tenant_id,),
            ).fetchall()
            return [self._cache_row(row) for row in rows]

    def get(self, node_id: str) -> Node:
        with self._lock:
            row = self.db.execute(
                "SELECT * FROM hive_v1_nodes WHERE node_id=?", (node_id,)
            ).fetchone()
            return self._cache_row(row)

    def require_active(self, node_id: str) -> Node:
        node = self.get(node_id)
        if node.status != "active":
            raise PermissionError(f"node is not active: {node.status}")
        return node
