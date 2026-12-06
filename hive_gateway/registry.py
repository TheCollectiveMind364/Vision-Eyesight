"""Node registry with optional SQLite persistence and explicit trust transitions."""
import base64
import hashlib
import json
from .database import connect_database
from .migrations import apply_migrations
import threading
from dataclasses import dataclass, field, replace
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
    """Explicit enrollment, approval, and revocation; clients cannot self-approve."""

    VALID_ROLES = frozenset({"primary_admin", "secondary"})

    def __init__(self, database: str | Path | None = None):
        self._nodes: dict[str, Node] = {}
        self._lock = threading.RLock()
        self.db = None
        self.is_postgres = False
        if database is not None:
            self.db, self.is_postgres = connect_database(database)
            apply_migrations(self.db, is_postgres=self.is_postgres)
            for row in self.db.execute("SELECT * FROM hive_v1_nodes").fetchall():
                node = Node(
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
                self._nodes[node.node_id] = node

    @staticmethod
    def _from_row(row) -> Node:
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

    def _cache_row(self, row) -> Node:
        loaded = self._from_row(row)
        existing = self._nodes.get(loaded.node_id)
        if existing is not None:
            existing.__dict__.update(loaded.__dict__)
            return existing
        self._nodes[loaded.node_id] = loaded
        return loaded

    def _persist(self, node: Node, *, event: str | None = None, actor: str = "system") -> None:
        if self.db is None:
            return
        self.db.execute("BEGIN IMMEDIATE")
        try:
            if event == "node_registered":
                cursor = self.db.execute(
                    """INSERT INTO hive_v1_nodes
                       (node_id,tenant_id,capabilities_json,public_key_b64,key_fingerprint,
                        role,status,approved_at,revoked_at,last_seen_at)
                       VALUES(?,?,?,?,?,?,?,?,?,?)
                       ON CONFLICT(node_id) DO NOTHING""",
                    (
                        node.node_id, node.tenant_id, json.dumps(sorted(node.capabilities)),
                        node.public_key_b64, node.key_fingerprint, node.role, node.status,
                        node.approved_at, node.revoked_at, node.last_seen_at,
                    ),
                )
                if cursor.rowcount != 1:
                    raise ValueError("node already exists in the persistent registry")
            elif event == "node_approved":
                cursor = self.db.execute(
                    """UPDATE hive_v1_nodes
                       SET status='active', approved_at=?
                       WHERE node_id=? AND status='pending'""",
                    (node.approved_at, node.node_id),
                )
                if cursor.rowcount != 1:
                    current = self.db.execute(
                        "SELECT status FROM hive_v1_nodes WHERE node_id=?", (node.node_id,)
                    ).fetchone()
                    if current is None:
                        raise ValueError("unknown node")
                    if current["status"] == "revoked":
                        raise ValueError("revoked nodes cannot be re-approved")
                    # A concurrent administrator may already have approved it.
                    if current["status"] != "active":
                        raise ValueError("node approval could not be committed")
                    self.db.commit()
                    return
            elif event == "node_revoked":
                cursor = self.db.execute(
                    """UPDATE hive_v1_nodes
                       SET status='revoked', revoked_at=?
                       WHERE node_id=? AND status!='revoked'""",
                    (node.revoked_at, node.node_id),
                )
                if cursor.rowcount != 1:
                    current = self.db.execute(
                        "SELECT status FROM hive_v1_nodes WHERE node_id=?", (node.node_id,)
                    ).fetchone()
                    if current is None:
                        raise ValueError("unknown node")
                    if current["status"] != "revoked":
                        raise ValueError("node revocation could not be committed")
                    self.db.commit()
                    return
            else:
                # Heartbeats may update liveness only. They must never write a
                # stale cached status over a concurrent revocation.
                cursor = self.db.execute(
                    """UPDATE hive_v1_nodes SET last_seen_at=?
                       WHERE node_id=? AND status='active'""",
                    (node.last_seen_at, node.node_id),
                )
                if cursor.rowcount != 1:
                    raise PermissionError("node is not active")

            if event is not None:
                self.db.execute(
                    "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
                    (
                        event,
                        None,
                        actor,
                        json.dumps({
                            "node_id": node.node_id,
                            "tenant_id": node.tenant_id,
                            "role": node.role,
                            "status": node.status,
                            "key_fingerprint": node.key_fingerprint,
                        }, sort_keys=True),
                        datetime.now(timezone.utc).isoformat(),
                    ),
                )
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise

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
        fingerprint = hashlib.sha256(raw_key).hexdigest()

        with self._lock:
            existing = self._nodes.get(node_id)
            if self.db is not None:
                # The durable registry is authoritative even when this process
                # already has a cached object. A deleted row must never be
                # resurrected as an active identity from stale memory.
                row = self.db.execute(
                    "SELECT * FROM hive_v1_nodes WHERE node_id=?", (node_id,)
                ).fetchone()
                if row is None:
                    self._nodes.pop(node_id, None)
                    existing = None
                else:
                    existing = self._cache_row(row)

            if existing is not None:
                same_identity = (
                    existing.tenant_id == tenant_id
                    and existing.capabilities == capability_set
                    and existing.public_key_b64 == public_key_b64
                    and existing.role == role
                )
                if not same_identity:
                    raise ValueError("node already exists with different trusted configuration")
                return existing
            if role == "primary_admin" and any(
                node.tenant_id == tenant_id and node.role == "primary_admin"
                for node in self._nodes.values()
            ):
                raise ValueError("tenant already has a primary admin node")
            node = Node(
                node_id=node_id,
                tenant_id=tenant_id,
                capabilities=capability_set,
                public_key_b64=public_key_b64,
                key_fingerprint=fingerprint,
                role=role,
            )
            # Persist before publishing the node in the in-memory cache. If the
            # database transaction fails, callers must not observe an uncommitted node.
            self._persist(node, event="node_registered")
            self._nodes[node_id] = node
            return node

    def approve(self, node_id: str, *, actor: str = "system") -> Node:
        with self._lock:
            node = self.get(node_id)
            if node.status == "revoked":
                raise ValueError("revoked nodes cannot be re-approved")
            if node.status != "active":
                updated = replace(
                    node,
                    status="active",
                    approved_at=datetime.now(timezone.utc).isoformat(),
                )
                # Commit the durable state and audit record before mutating the
                # shared cache object returned to other parts of this process.
                self._persist(updated, event="node_approved", actor=actor)
                node.__dict__.update(updated.__dict__)
            return node

    def revoke(self, node_id: str, *, actor: str = "system") -> Node:
        with self._lock:
            node = self.get(node_id)
            if node.status != "revoked":
                updated = replace(
                    node,
                    status="revoked",
                    revoked_at=datetime.now(timezone.utc).isoformat(),
                )
                self._persist(updated, event="node_revoked", actor=actor)
                node.__dict__.update(updated.__dict__)
            return node

    def record_heartbeat(self, node_id: str) -> Node:
        with self._lock:
            node = self.require_active(node_id)
            updated = replace(node, last_seen_at=datetime.now(timezone.utc).isoformat())
            self._persist(updated)
            node.__dict__.update(updated.__dict__)
            return node

    def list_for_tenant(self, tenant_id: str) -> list[Node]:
        with self._lock:
            if self.db is not None:
                rows = self.db.execute(
                    "SELECT * FROM hive_v1_nodes WHERE tenant_id=? ORDER BY node_id",
                    (tenant_id,),
                ).fetchall()
                return [self._cache_row(row) for row in rows]
            return sorted(
                (node for node in self._nodes.values() if node.tenant_id == tenant_id),
                key=lambda node: node.node_id,
            )

    def get(self, node_id: str) -> Node:
        with self._lock:
            if self.db is not None:
                row = self.db.execute(
                    "SELECT * FROM hive_v1_nodes WHERE node_id=?", (node_id,)
                ).fetchone()
                if row is not None:
                    return self._cache_row(row)
                # A configured database is authoritative. Never fall back to a
                # stale in-memory identity if its durable registry row vanished.
                self._nodes.pop(node_id, None)
                raise ValueError("unknown node")
            try:
                return self._nodes[node_id]
            except KeyError as exc:
                raise ValueError("unknown node") from exc

    def require_active(self, node_id: str) -> Node:
        node = self.get(node_id)
        if node.status != "active":
            raise PermissionError(f"node is not active: {node.status}")
        return node

    def close(self) -> None:
        if self.db is not None:
            self.db.close()
