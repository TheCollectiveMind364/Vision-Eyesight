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
    status: str = "pending"
    approved_at: str | None = None
    revoked_at: str | None = None

class NodeRegistry:
    """Explicit enrollment, approval, and revocation; clients cannot self-approve."""
    def __init__(self):
        self._nodes: dict[str, Node] = {}

    def register(self, node_id: str, tenant_id: str, capabilities: Iterable[str] = (), public_key_b64: str = "") -> Node:
        if not node_id.strip() or not tenant_id.strip():
            raise ValueError("node_id and tenant_id are required")
        if node_id in self._nodes:
            raise ValueError("node already exists")
        try:
            raw_key = base64.b64decode(public_key_b64, validate=True)
        except (ValueError, TypeError) as exc:
            raise ValueError("a valid Ed25519 public key is required") from exc
        if len(raw_key) != 32:
            raise ValueError("Ed25519 public keys must be 32 bytes")
        import hashlib
        node = Node(node_id, tenant_id, frozenset(capabilities), public_key_b64,
                    hashlib.sha256(raw_key).hexdigest())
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
