"""In-memory registry with explicit approval and pinned Ed25519 public identities."""
import base64
import hashlib
import threading
from dataclasses import dataclass, field
from datetime import datetime, timezone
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

    def __init__(self):
        self._nodes: dict[str, Node] = {}
        self._lock = threading.RLock()
        self.audit_events: list[dict] = []

    def _record_audit(self, event: str, node: Node, *, actor: str = "system", **detail):
        self.audit_events.append({
            "event": event,
            "actor": actor,
            "at": datetime.now(timezone.utc).isoformat(),
            "detail": {
                "node_id": node.node_id,
                "tenant_id": node.tenant_id,
                "role": node.role,
                "status": node.status,
                "key_fingerprint": node.key_fingerprint,
                **detail,
            },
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
        if node_id in self._nodes:
            raise ValueError("node already exists")
        if role == "primary_admin" and any(
            node.tenant_id == tenant_id and node.role == "primary_admin"
            for node in self._nodes.values()
        ):
            raise ValueError("tenant already has a primary admin node")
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
        self._nodes[node_id] = node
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
                self._record_audit("node_approved", node, actor=actor)
            return node

    def revoke(self, node_id: str, *, actor: str = "system") -> Node:
        with self._lock:
            node = self.get(node_id)
            if node.status != "revoked":
                node.status = "revoked"
                node.revoked_at = datetime.now(timezone.utc).isoformat()
                self._record_audit("node_revoked", node, actor=actor)
            return node

    def apply_persisted_revocations(self, revoked_node_ids: Iterable[str]) -> None:
        """Re-apply revocations that were persisted outside the in-memory registry."""
        with self._lock:
            for node_id in revoked_node_ids:
                if node_id in self._nodes and self._nodes[node_id].status != "revoked":
                    node = self._nodes[node_id]
                    node.status = "revoked"
                    node.revoked_at = datetime.now(timezone.utc).isoformat()
                    self._record_audit("node_revoked_restored", node, actor="system")

    def record_heartbeat(self, node_id: str) -> Node:
        with self._lock:
            node = self.require_active(node_id)
            node.last_seen_at = datetime.now(timezone.utc).isoformat()
            return node

    def list_for_tenant(self, tenant_id: str) -> list[Node]:
        with self._lock:
            return sorted(
                (node for node in self._nodes.values() if node.tenant_id == tenant_id),
                key=lambda node: node.node_id,
            )

    def get(self, node_id: str) -> Node:
        with self._lock:
            try:
                return self._nodes[node_id]
            except KeyError as exc:
                raise ValueError("unknown node") from exc

    def require_active(self, node_id: str) -> Node:
        node = self.get(node_id)
        if node.status != "active":
            raise PermissionError(f"node is not active: {node.status}")
        return node
