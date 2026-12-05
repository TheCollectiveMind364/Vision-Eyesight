"""Policy-checking local gateway simulator backed by SQLite.
No network listener, production key custody, or business-action executor.
"""
import hashlib
import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from .identity import verify_envelope
from .registry import NodeRegistry

class GatewayError(Exception):
    """A message was rejected by local gateway policy."""

class HiveGateway:
    ALLOWED_TYPES = frozenset({"event", "query", "ack", "task_proposal"})

    def __init__(self, registry: NodeRegistry, database: str | Path = ":memory:"):
        self.registry = registry
        self.db = sqlite3.connect(str(database))
        self.db.row_factory = sqlite3.Row
        self.db.execute("CREATE TABLE IF NOT EXISTS messages (message_id TEXT PRIMARY KEY, payload_hash TEXT NOT NULL, sender TEXT NOT NULL, recipient TEXT NOT NULL, tenant_id TEXT NOT NULL, status TEXT NOT NULL, envelope_json TEXT NOT NULL, created_at TEXT NOT NULL)")
        self.db.execute("CREATE TABLE IF NOT EXISTS audit (id INTEGER PRIMARY KEY AUTOINCREMENT, event TEXT NOT NULL, message_id TEXT, actor TEXT, detail TEXT NOT NULL, at TEXT NOT NULL)")
        self.db.commit()

    @staticmethod
    def _parse_time(value: str) -> datetime:
        try:
            parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
            if parsed.tzinfo is None:
                raise ValueError
            return parsed.astimezone(timezone.utc)
        except (AttributeError, TypeError, ValueError) as exc:
            raise GatewayError("timestamps must be timezone-aware ISO-8601 values") from exc

    def _audit(self, event, message_id, actor, detail):
        self.db.execute("INSERT INTO audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
                        (event, message_id, actor, detail, datetime.now(timezone.utc).isoformat()))
        self.db.commit()

    def receive(self, envelope: dict[str, Any]) -> dict[str, str]:
        required = {"message_id", "protocol_version", "sender", "recipient", "message_type",
                    "created_at", "expires_at", "scope", "payload", "signature"}
        missing = required - envelope.keys()
        if missing:
            raise GatewayError("missing envelope fields: " + ", ".join(sorted(missing)))
        message_id = str(envelope["message_id"])
        sender_id, recipient_id = str(envelope["sender"]), str(envelope["recipient"])
        try:
            sender = self.registry.require_active(sender_id)
            recipient = self.registry.require_active(recipient_id)
        except (ValueError, PermissionError) as exc:
            self._audit("rejected", message_id, sender_id, str(exc))
            raise GatewayError(str(exc)) from exc
        if not verify_envelope(envelope, sender.public_key_b64):
            self._audit("rejected", message_id, sender_id, "invalid Ed25519 signature")
            raise GatewayError("sender signature verification failed")
        if envelope["protocol_version"] != "1.0":
            raise GatewayError("unsupported protocol version")
        if envelope["message_type"] not in self.ALLOWED_TYPES:
            raise GatewayError("message type is not permitted")
        if sender.tenant_id != recipient.tenant_id:
            self._audit("rejected", message_id, sender_id, "cross-tenant route denied")
            raise GatewayError("cross-tenant routing is denied")
        scope = envelope["scope"]
        if not isinstance(scope, str) or not scope or scope not in sender.capabilities:
            raise GatewayError("sender is not authorized for requested scope")
        if scope not in recipient.capabilities:
            raise GatewayError("recipient does not declare requested scope")
        now = datetime.now(timezone.utc)
        created, expires = self._parse_time(envelope["created_at"]), self._parse_time(envelope["expires_at"])
        if created > now or expires <= now or expires <= created:
            raise GatewayError("message is expired or has invalid time bounds")
        encoded = json.dumps(envelope, sort_keys=True, separators=(",", ":"))
        digest = hashlib.sha256(encoded.encode("utf-8")).hexdigest()
        prior = self.db.execute("SELECT payload_hash,status FROM messages WHERE message_id=?", (message_id,)).fetchone()
        if prior:
            if prior["payload_hash"] != digest:
                raise GatewayError("message ID replayed with different content")
            return {"message_id": message_id, "status": prior["status"], "duplicate": "true"}
        self.db.execute("INSERT INTO messages(message_id,payload_hash,sender,recipient,tenant_id,status,envelope_json,created_at) VALUES(?,?,?,?,?,?,?,?)",
            (message_id, digest, sender_id, recipient_id, sender.tenant_id, "received", encoded, now.isoformat()))
        self.db.commit()
        self._audit("received", message_id, sender_id, "signature verified; routed to " + recipient_id)
        return {"message_id": message_id, "status": "received", "duplicate": "false"}

    def acknowledge(self, message_id: str, status: str, actor_node_id: str) -> dict[str, str]:
        if status not in {"accepted", "processed", "failed", "rejected"}:
            raise GatewayError("invalid acknowledgement status")
        actor = self.registry.require_active(actor_node_id)
        row = self.db.execute("SELECT recipient,tenant_id FROM messages WHERE message_id=?", (message_id,)).fetchone()
        if row is None:
            raise GatewayError("unknown message")
        if row["recipient"] != actor_node_id or row["tenant_id"] != actor.tenant_id:
            raise GatewayError("only the authorized recipient may acknowledge")
        self.db.execute("UPDATE messages SET status=? WHERE message_id=?", (status, message_id))
        self.db.commit()
        self._audit(status, message_id, actor_node_id, "recipient acknowledgement")
        return {"message_id": message_id, "status": status}

    def pending_for(self, recipient_node_id: str) -> list[dict[str, Any]]:
        recipient = self.registry.require_active(recipient_node_id)
        rows = self.db.execute("SELECT envelope_json,status FROM messages WHERE recipient=? AND tenant_id=? AND status='received' ORDER BY created_at", (recipient_node_id, recipient.tenant_id)).fetchall()
        return [{"envelope": json.loads(row["envelope_json"]), "status": row["status"]} for row in rows]

    def audit_events(self) -> list[dict[str, Any]]:
        return [dict(row) for row in self.db.execute("SELECT * FROM audit ORDER BY id").fetchall()]

    def close(self):
        self.db.close()
