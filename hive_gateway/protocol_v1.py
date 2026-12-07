"""Schema-conformant Hive v1 gateway simulator.

This is a local, synthetic-data protocol implementation. It opens no network
listener and is not a production service.
"""
from __future__ import annotations

import base64
import hashlib
import json
import sqlite3
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

from jsonschema import Draft202012Validator, FormatChecker

from .identity import verify_envelope
from .registry import NodeRegistry


class ProtocolError(Exception):
    """A v1 envelope failed schema, trust, or routing policy."""


def canonical_json(value: Any) -> bytes:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def payload_digest(payload: dict[str, Any]) -> str:
    return hashlib.sha256(canonical_json(payload)).hexdigest()


def _utc_timestamp(value: str) -> datetime:
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
        if parsed.tzinfo is None:
            raise ValueError
        return parsed.astimezone(timezone.utc)
    except (AttributeError, TypeError, ValueError) as exc:
        raise ProtocolError("timestamps must be timezone-aware ISO-8601 values") from exc


class HiveProtocolV1Gateway:
    """Validates the normative v1 schema and enforces local node policy."""

    def __init__(
        self,
        registry: NodeRegistry,
        database: str | Path = ":memory:",
        *,
        policy_revision: int = 1,
        max_envelope_bytes: int = 64 * 1024,
        max_clock_skew_seconds: int = 60,
    ):
        if policy_revision < 1 or max_envelope_bytes < 1024 or max_clock_skew_seconds < 0:
            raise ValueError("invalid gateway limits")
        self.registry = registry
        self.policy_revision = policy_revision
        self.max_envelope_bytes = max_envelope_bytes
        self.max_clock_skew_seconds = max_clock_skew_seconds
        schema_path = Path(__file__).resolve().parents[1] / "schemas" / "hive" / "message-envelope.schema.json"
        schema = json.loads(schema_path.read_text(encoding="utf-8"))
        self.validator = Draft202012Validator(schema, format_checker=FormatChecker())
        self.db = sqlite3.connect(str(database), check_same_thread=False)
        self.db.row_factory = sqlite3.Row
        self.db.execute("""CREATE TABLE IF NOT EXISTS hive_v1_messages (
            message_id TEXT PRIMARY KEY, content_hash TEXT NOT NULL,
            sender TEXT NOT NULL, recipient TEXT NOT NULL, tenant_id TEXT NOT NULL,
            status TEXT NOT NULL, envelope_json TEXT NOT NULL, received_at TEXT NOT NULL
        )""")
        self.db.execute("""CREATE TABLE IF NOT EXISTS hive_v1_audit (
            id INTEGER PRIMARY KEY AUTOINCREMENT, event TEXT NOT NULL,
            message_id TEXT, actor TEXT, detail TEXT NOT NULL, at TEXT NOT NULL
        )""")
        self.db.execute("""CREATE TABLE IF NOT EXISTS hive_v1_acknowledgements (
            ack_id TEXT PRIMARY KEY, original_message_id TEXT UNIQUE NOT NULL,
            content_hash TEXT NOT NULL, status TEXT NOT NULL,
            envelope_json TEXT NOT NULL, received_at TEXT NOT NULL
        )""")
        self.db.commit()

    def _audit(self, event: str, message_id: str, actor: str, detail: str) -> None:
        self.db.execute(
            "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
            (event, message_id, actor, detail, datetime.now(timezone.utc).isoformat()),
        )
        self.db.commit()

    def receive(self, envelope: dict[str, Any]) -> dict[str, str]:
        if not isinstance(envelope, dict):
            raise ProtocolError("envelope must be a JSON object")
        errors = sorted(self.validator.iter_errors(envelope), key=lambda e: list(e.path))
        if errors:
            raise ProtocolError("schema validation failed: " + errors[0].message)
        encoded = canonical_json(envelope)
        if len(encoded) > self.max_envelope_bytes:
            raise ProtocolError("envelope exceeds configured size limit")

        message_id = envelope["message_id"]
        sender_id = envelope["sender_node_id"]
        recipient_id = envelope["recipient_node_id"]
        try:
            sender = self.registry.require_active(sender_id)
            recipient = self.registry.require_active(recipient_id)
        except (ValueError, PermissionError) as exc:
            self._audit("rejected", message_id, sender_id, str(exc))
            raise ProtocolError(str(exc)) from exc

        if not verify_envelope(envelope, sender.public_key_b64):
            self._audit("rejected", message_id, sender_id, "invalid Ed25519 signature")
            raise ProtocolError("sender signature verification failed")
        if envelope["policy_revision"] != self.policy_revision:
            raise ProtocolError("unsupported policy revision")
        if sender.tenant_id != recipient.tenant_id:
            self._audit("rejected", message_id, sender_id, "cross-tenant route denied")
            raise ProtocolError("cross-tenant routing is denied")
        scope = envelope["scope"]
        if scope not in sender.capabilities or scope not in recipient.capabilities:
            raise ProtocolError("sender or recipient is not authorized for requested scope")
        if payload_digest(envelope["payload"]) != envelope["payload_sha256"].lower():
            raise ProtocolError("payload hash verification failed")

        now = datetime.now(timezone.utc)
        created = _utc_timestamp(envelope["created_at"])
        expires = _utc_timestamp(envelope["expires_at"])
        if created > now + timedelta(seconds=self.max_clock_skew_seconds):
            raise ProtocolError("message creation time is too far in the future")
        if expires <= now or expires <= created:
            raise ProtocolError("message is expired or has invalid time bounds")

        content_hash = hashlib.sha256(encoded).hexdigest()
        prior = self.db.execute(
            "SELECT content_hash,status FROM hive_v1_messages WHERE message_id=?", (message_id,)
        ).fetchone()
        if prior:
            if prior["content_hash"] != content_hash:
                self._audit("rejected", message_id, sender_id, "message ID reused with different content")
                raise ProtocolError("message ID replayed with different content")
            return {"message_id": message_id, "status": prior["status"], "duplicate": "true"}

        self.db.execute(
            """INSERT INTO hive_v1_messages
               (message_id,content_hash,sender,recipient,tenant_id,status,envelope_json,received_at)
               VALUES(?,?,?,?,?,?,?,?)""",
            (message_id, content_hash, sender_id, recipient_id, sender.tenant_id,
             "received", encoded.decode("utf-8"), now.isoformat()),
        )
        self.db.commit()
        self._audit("received", message_id, sender_id, "schema, signature, hash, scope, and tenant verified")
        return {"message_id": message_id, "status": "received", "duplicate": "false"}

    def pending_for(self, recipient_node_id: str) -> list[dict[str, Any]]:
        recipient = self.registry.require_active(recipient_node_id)
        rows = self.db.execute(
            """SELECT envelope_json,status FROM hive_v1_messages
               WHERE recipient=? AND tenant_id=? AND status='received' ORDER BY received_at""",
            (recipient_node_id, recipient.tenant_id),
        ).fetchall()
        return [{"envelope": json.loads(row["envelope_json"]), "status": row["status"]} for row in rows]

    def pending_page_for(
        self,
        recipient_node_id: str,
        *,
        limit: int = 50,
        cursor: str | None = None,
    ) -> dict[str, Any]:
        """Return a bounded, keyset-paginated inbox page with an opaque cursor."""
        if not isinstance(limit, int) or isinstance(limit, bool) or not 1 <= limit <= 100:
            raise ProtocolError("inbox page size must be between 1 and 100")
        recipient = self.registry.require_active(recipient_node_id)
        after_received_at = ""
        after_message_id = ""
        if cursor is not None:
            if not isinstance(cursor, str) or not cursor or len(cursor) > 512:
                raise ProtocolError("invalid inbox cursor")
            try:
                padding = "=" * (-len(cursor) % 4)
                decoded = base64.urlsafe_b64decode(cursor + padding)
                position = json.loads(decoded.decode("utf-8"))
                if (
                    not isinstance(position, list)
                    or len(position) != 2
                    or not all(isinstance(value, str) and value for value in position)
                ):
                    raise ValueError
                after_received_at, after_message_id = position
            except (ValueError, TypeError, UnicodeDecodeError, json.JSONDecodeError) as exc:
                raise ProtocolError("invalid inbox cursor") from exc

        rows = self.db.execute(
            """SELECT message_id,envelope_json,status,received_at
               FROM hive_v1_messages
               WHERE recipient=? AND tenant_id=? AND status='received'
                 AND (received_at > ? OR (received_at = ? AND message_id > ?))
               ORDER BY received_at,message_id LIMIT ?""",
            (
                recipient_node_id, recipient.tenant_id,
                after_received_at, after_received_at, after_message_id, limit + 1,
            ),
        ).fetchall()
        has_more = len(rows) > limit
        page_rows = rows[:limit]
        messages = [
            {"envelope": json.loads(row["envelope_json"]), "status": row["status"]}
            for row in page_rows
        ]
        next_cursor = None
        if has_more and page_rows:
            last = page_rows[-1]
            raw = json.dumps([last["received_at"], last["message_id"]], separators=(",", ":")).encode("utf-8")
            next_cursor = base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")
        return {"messages": messages, "next_cursor": next_cursor}

    def acknowledge(self, envelope: dict[str, Any]) -> dict[str, str]:
        """Verify a signed acknowledgement and atomically update its original message."""
        if not isinstance(envelope, dict):
            raise ProtocolError("acknowledgement must be a JSON object")
        errors = sorted(self.validator.iter_errors(envelope), key=lambda e: list(e.path))
        if errors:
            raise ProtocolError("acknowledgement schema validation failed: " + errors[0].message)
        if envelope.get("message_type") != "ack":
            raise ProtocolError("message_type must be ack")
        encoded = canonical_json(envelope)
        if len(encoded) > self.max_envelope_bytes:
            raise ProtocolError("acknowledgement exceeds configured size limit")

        sender_id = envelope["sender_node_id"]
        recipient_id = envelope["recipient_node_id"]
        try:
            sender = self.registry.require_active(sender_id)
            recipient = self.registry.require_active(recipient_id)
        except (ValueError, PermissionError) as exc:
            raise ProtocolError("acknowledgement node is not active") from exc
        if sender.tenant_id != recipient.tenant_id:
            raise ProtocolError("cross-tenant acknowledgement is denied")
        if not verify_envelope(envelope, sender.public_key_b64):
            raise ProtocolError("acknowledgement signature verification failed")
        if envelope["policy_revision"] != self.policy_revision:
            raise ProtocolError("unsupported policy revision")
        scope = envelope["scope"]
        if scope not in sender.capabilities or scope not in recipient.capabilities:
            raise ProtocolError("sender or recipient is not authorized for acknowledgement scope")
        if payload_digest(envelope["payload"]) != envelope["payload_sha256"].lower():
            raise ProtocolError("acknowledgement payload hash verification failed")

        now = datetime.now(timezone.utc)
        created = _utc_timestamp(envelope["created_at"])
        expires = _utc_timestamp(envelope["expires_at"])
        if created > now + timedelta(seconds=self.max_clock_skew_seconds):
            raise ProtocolError("acknowledgement creation time is too far in the future")
        if expires <= now or expires <= created:
            raise ProtocolError("acknowledgement is expired or has invalid time bounds")

        acknowledgement = envelope["acknowledgement"]
        status = acknowledgement["status"]
        original_message_id = envelope["correlation_id"]
        payload_data = envelope["payload"].get("data", {})
        if payload_data.get("message_id") != original_message_id:
            raise ProtocolError("acknowledgement payload does not match correlation ID")

        original = self.db.execute(
            """SELECT message_id,sender,recipient,tenant_id,status,envelope_json
               FROM hive_v1_messages WHERE message_id=?""",
            (original_message_id,),
        ).fetchone()
        if (
            original is None
            or original["sender"] != recipient_id
            or original["recipient"] != sender_id
            or original["tenant_id"] != sender.tenant_id
        ):
            raise ProtocolError("acknowledgement does not match a message delivered to this node")
        original_envelope = json.loads(original["envelope_json"])
        if envelope["scope"] != original_envelope.get("scope"):
            raise ProtocolError("acknowledgement scope does not match the original message")

        ack_id = envelope["message_id"]
        content_hash = hashlib.sha256(encoded).hexdigest()
        received_at = now.isoformat()
        self.db.execute("BEGIN IMMEDIATE")
        try:
            prior_id = self.db.execute(
                "SELECT content_hash,original_message_id,status FROM hive_v1_acknowledgements WHERE ack_id=?",
                (ack_id,),
            ).fetchone()
            if prior_id is not None:
                if prior_id["content_hash"] != content_hash or prior_id["original_message_id"] != original_message_id:
                    raise ProtocolError("acknowledgement ID reused with different content")
                self.db.rollback()
                return {"ack_id": ack_id, "message_id": original_message_id, "status": prior_id["status"], "duplicate": "true"}

            prior_message = self.db.execute(
                "SELECT ack_id,content_hash,status FROM hive_v1_acknowledgements WHERE original_message_id=?",
                (original_message_id,),
            ).fetchone()
            if prior_message is not None:
                raise ProtocolError("message already has an acknowledgement")

            updated = self.db.execute(
                "UPDATE hive_v1_messages SET status=? WHERE message_id=? AND status='received'",
                (status, original_message_id),
            )
            if updated.rowcount != 1:
                raise ProtocolError("message is no longer awaiting acknowledgement")

            self.db.execute(
                """INSERT INTO hive_v1_acknowledgements
                   (ack_id,original_message_id,content_hash,status,envelope_json,received_at)
                   VALUES(?,?,?,?,?,?)""",
                (ack_id, original_message_id, content_hash, status, encoded.decode("utf-8"), received_at),
            )
            detail = json.dumps({
                "ack_id": ack_id,
                "original_message_id": original_message_id,
                "sender_node_id": sender_id,
                "recipient_node_id": recipient_id,
                "status": status,
            }, sort_keys=True)
            self.db.execute(
                "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
                ("acknowledged", original_message_id, sender_id, detail, received_at),
            )
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise

        return {"ack_id": ack_id, "message_id": original_message_id, "status": status, "duplicate": "false"}

    def audit_events(self) -> list[dict[str, Any]]:
        return [dict(row) for row in self.db.execute("SELECT * FROM hive_v1_audit ORDER BY id").fetchall()]

    def close(self) -> None:
        self.db.close()
