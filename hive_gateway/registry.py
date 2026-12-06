"""In-memory registry with explicit approval and pinned Ed25519 public identities."""
import base64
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
        import hashlib

        node = Node(
            node_id=node_id,
            tenant_id=tenant_id,
            capabilities=frozenset(capabilities),
            public_key_b64=public_key_b64,
            key_fingerprint=hashlib.sha256(raw_key).hexdigest(),
            role=role,
        )
        self._nodes[node_id] = node
        return node

    def approve(self, node_id: str) -> Node:
        node = self.get(node_id)
        if node.status == "revoked":
            raise ValueError("revoked nodes cannot be re-approved")
        node.status = "active"
        node.approved_at = datetime.now(timezone.utc).isoformat()
        return node

    def revoke(self, node_id: str) -> Node:
        node = self.get(node_id)
        node.status = "revoked"
        node.revoked_at = datetime.now(timezone.utc).isoformat()
        return node

    def record_heartbeat(self, node_id: str) -> Node:
        node = self.require_active(node_id)
        node.last_seen_at = datetime.now(timezone.utc).isoformat()
        return node

    def list_for_tenant(self, tenant_id: str) -> list[Node]:
        return sorted(
            (node for node in self._nodes.values() if node.tenant_id == tenant_id),
            key=lambda node: node.node_id,
        )

    def get(self, node_id: str) -> Node:
        try:
            return self._nodes[node_id]
        except KeyError as exc:
            raise ValueError("unknown node") from exc

    def require_active(self, node_id: str) -> Node:
        node = self.get(node_id)
        if node.status != "active":
            raise PermissionError(f"node is not active: {node.status}")
        return node
