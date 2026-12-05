"""In-memory node registry for deterministic local Hive simulations."""
from dataclasses import dataclass, field
from datetime import datetime, timezone
from typing import Iterable

@dataclass
class Node:
    node_id: str
    tenant_id: str
    capabilities: frozenset[str] = field(default_factory=frozenset)
    status: str = "pending"
    approved_at: str | None = None
    revoked_at: str | None = None

class NodeRegistry:
    """Explicit enrollment, approval, and revocation; no client self-approval."""
    def __init__(self):
        self._nodes: dict[str, Node] = {}

    def register(self, node_id: str, tenant_id: str, capabilities: Iterable[str] = ()) -> Node:
        if not node_id.strip() or not tenant_id.strip():
            raise ValueError("node_id and tenant_id are required")
        if node_id in self._nodes:
            raise ValueError("node already exists")
        node = Node(node_id, tenant_id, frozenset(capabilities))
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
