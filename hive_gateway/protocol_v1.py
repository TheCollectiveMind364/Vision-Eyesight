"""Schema-conformant Hive v1 gateway simulator.

This is a local, synthetic-data protocol implementation. It opens no network
listener and is not a production service.
"""
from __future__ import annotations

import hashlib
import json
import threading
from functools import wraps
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

from jsonschema import Draft202012Validator, FormatChecker

from .database import connect_database
from .identity import verify_envelope
from .registry import NodeRegistry


def _serialize_db(method):
    @wraps(method)
    def wrapped(self, *args, **kwargs):
        with self._db_lock:
            return method(self, *args, **kwargs)
    return wrapped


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
        self._db_lock = threading.RLock()
        self.registry = registry
        self.policy_revision = policy_revision
        self.max_envelope_bytes = max_envelope_bytes
        self.max_clock_skew_seconds = max_clock_skew_seconds
        schema_path = Path(__file__).resolve().parents[1] / "schemas" / "hive" / "message-envelope.schema.json"
        schema = json.loads(schema_path.read_text(encoding="utf-8"))
        self.validator = Draft202012Validator(schema, format_checker=FormatChecker())
        self.db, self.is_postgres = connect_database(database)
        self.db.execute("""CREATE TABLE IF NOT EXISTS hive_v1_messages (
            message_id TEXT PRIMARY KEY, content_hash TEXT NOT NULL,
            sender TEXT NOT NULL, recipient TEXT NOT NULL, tenant_id TEXT NOT NULL,
            status TEXT NOT NULL, envelope_json TEXT NOT NULL, received_at TEXT NOT NULL
        )""")
        audit_id_type = "BIGSERIAL PRIMARY KEY" if self.is_postgres else "INTEGER PRIMARY KEY AUTOINCREMENT"
        self.db.execute(f"""CREATE TABLE IF NOT EXISTS hive_v1_audit (
            id {audit_id_type}, event TEXT NOT NULL,
            message_id TEXT, actor TEXT, detail TEXT NOT NULL, at TEXT NOT NULL
        )""")
        self.db.execute("""CREATE TABLE IF NOT EXISTS hive_v1_acks (
            ack_id TEXT PRIMARY KEY, message_id TEXT NOT NULL, node_id TEXT NOT NULL,
            status TEXT NOT NULL, content_hash TEXT NOT NULL, ack_json TEXT NOT NULL,
            received_at TEXT NOT NULL
        )""")
        self.db.commit()

    @_serialize_db
    def _audit(self, event: str, message_id: str, actor: str, detail: str) -> None:
        self.db.execute(
            "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
            (event, message_id, actor, detail, datetime.now(timezone.utc).isoformat()),
        )
        self.db.commit()

    @_serialize_db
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
        self.db.execute("BEGIN IMMEDIATE")
        try:
            if self.is_postgres:
                self.db.execute("SELECT pg_advisory_xact_lock(hashtext(?))", (message_id,))
            prior = self.db.execute(
                "SELECT content_hash,status FROM hive_v1_messages WHERE message_id=?", (message_id,)
            ).fetchone()
            if prior:
                if prior["content_hash"] != content_hash:
                    self.db.execute(
                        "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
                        ("rejected", message_id, sender_id, "message ID reused with different content", now.isoformat()),
                    )
                    self.db.commit()
                    raise ProtocolError("message ID replayed with different content")
                self.db.commit()
                return {"message_id": message_id, "status": prior["status"], "duplicate": "true"}

            self.db.execute(
                """INSERT INTO hive_v1_messages
                   (message_id,content_hash,sender,recipient,tenant_id,status,envelope_json,received_at)
                   VALUES(?,?,?,?,?,?,?,?)""",
                (message_id, content_hash, sender_id, recipient_id, sender.tenant_id,
                 "received", encoded.decode("utf-8"), now.isoformat()),
            )
            self.db.execute(
                "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
                ("received", message_id, sender_id, "schema, signature, hash, scope, and tenant verified", now.isoformat()),
            )
            self.db.commit()
        except ProtocolError:
            raise
        except Exception:
            self.db.rollback()
            raise
        return {"message_id": message_id, "status": "received", "duplicate": "false"}

    @_serialize_db
    def pending_page_for(
        self, recipient_node_id: str, *, limit: int = 50, cursor: str | None = None
    ) -> dict[str, Any]:
        """Return a bounded inbox page with an opaque stable continuation cursor."""
        import base64

        if not isinstance(limit, int) or isinstance(limit, bool) or not 1 <= limit <= 100:
            raise ProtocolError("inbox limit must be between 1 and 100")
        recipient = self.registry.require_active(recipient_node_id)
        parameters: list[Any] = [recipient_node_id, recipient.tenant_id]
        cursor_clause = ""
        if cursor:
            if not isinstance(cursor, str) or len(cursor) > 512:
                raise ProtocolError("inbox cursor is invalid")
            try:
                decoded = base64.urlsafe_b64decode(cursor + "=" * (-len(cursor) % 4)).decode("utf-8")
                received_at, message_id = decoded.split("\\0", 1)
                if not received_at or not message_id:
                    raise ValueError
            except (ValueError, UnicodeDecodeError):
                raise ProtocolError("inbox cursor is invalid")
            cursor_clause = " AND (received_at > ? OR (received_at = ? AND message_id > ?))"
            parameters.extend([received_at, received_at, message_id])
        parameters.append(limit + 1)
        rows = self.db.execute(
            "SELECT message_id,envelope_json,status,received_at FROM hive_v1_messages "
            "WHERE recipient=? AND tenant_id=? AND status='received'"
            + cursor_clause
            + " ORDER BY received_at,message_id LIMIT ?",
            tuple(parameters),
        ).fetchall()
        has_more = len(rows) > limit
        page = rows[:limit]
        next_cursor = None
        if has_more and page:
            last = page[-1]
            raw = (last["received_at"] + "\\0" + last["message_id"]).encode("utf-8")
            next_cursor = base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")
        return {
            "messages": [
                {"envelope": json.loads(row["envelope_json"]), "status": row["status"]}
                for row in page
            ],
            "next_cursor": next_cursor,
        }

    @_serialize_db
    def pending_for(self, recipient_node_id: str) -> list[dict[str, Any]]:
        recipient = self.registry.require_active(recipient_node_id)
        rows = self.db.execute(
            """SELECT envelope_json,status FROM hive_v1_messages
               WHERE recipient=? AND tenant_id=? AND status='received' ORDER BY received_at""",
            (recipient_node_id, recipient.tenant_id),
        ).fetchall()
        return [{"envelope": json.loads(row["envelope_json"]), "status": row["status"]} for row in rows]

    @_serialize_db
    def acknowledge(self, ack: dict[str, Any]) -> dict[str, str]:
        """Verify and persist a signed recipient acknowledgement idempotently."""
        if not isinstance(ack, dict):
            raise ProtocolError("acknowledgement must be a JSON object")
        required = {"ack_id", "message_id", "node_id", "status", "created_at", "signature"}
        if set(ack) != required:
            raise ProtocolError("acknowledgement fields do not match the v1 contract")
        for field in ("ack_id", "message_id", "node_id", "status", "created_at", "signature"):
            if not isinstance(ack[field], str) or not ack[field] or len(ack[field]) > 4096:
                raise ProtocolError(f"acknowledgement {field} must be a non-empty bounded string")
        if len(ack["ack_id"]) > 128 or len(ack["message_id"]) > 128 or len(ack["node_id"]) > 128:
            raise ProtocolError("acknowledgement identifiers exceed the v1 limits")
        if ack["status"] not in {"received", "processed", "rejected"}:
            raise ProtocolError("unsupported acknowledgement status")
        try:
            node = self.registry.require_active(ack["node_id"])
        except (ValueError, PermissionError) as exc:
            raise ProtocolError("acknowledging node is not authorized") from exc
        if not verify_envelope(ack, node.public_key_b64):
            raise ProtocolError("acknowledgement signature verification failed")
        created = _utc_timestamp(ack["created_at"])
        now = datetime.now(timezone.utc)
        if created > now + timedelta(seconds=self.max_clock_skew_seconds) or created < now - timedelta(days=7):
            raise ProtocolError("acknowledgement timestamp is outside the accepted window")
        encoded = canonical_json(ack).decode("utf-8")
        content_hash = hashlib.sha256(encoded.encode("utf-8")).hexdigest()
        timestamp = now.isoformat()
        self.db.execute("BEGIN IMMEDIATE")
        try:
            if self.is_postgres:
                for lock_key in sorted((ack["ack_id"], ack["message_id"])):
                    self.db.execute("SELECT pg_advisory_xact_lock(hashtext(?))", (lock_key,))
            prior = self.db.execute(
                "SELECT content_hash,status FROM hive_v1_acks WHERE ack_id=?", (ack["ack_id"],)
            ).fetchone()
            if prior:
                if prior["content_hash"] != content_hash:
                    raise ProtocolError("acknowledgement ID reused with different content")
                self.db.commit()
                return {
                    "ack_id": ack["ack_id"], "message_id": ack["message_id"],
                    "status": prior["status"], "duplicate": "true"
                }
            message = self.db.execute(
                "SELECT recipient,tenant_id,status FROM hive_v1_messages WHERE message_id=?",
                (ack["message_id"],),
            ).fetchone()
            if message is None:
                raise ProtocolError("acknowledgement references an unknown message")
            if message["recipient"] != node.node_id or message["tenant_id"] != node.tenant_id:
                raise ProtocolError("only the authorized recipient may acknowledge this message")
            target = {"received": "received_acknowledged", "processed": "processed", "rejected": "rejected"}[ack["status"]]
            allowed = {
                "received": {"received_acknowledged", "processed", "rejected"},
                "received_acknowledged": {"processed", "rejected"},
            }
            if target not in allowed.get(message["status"], set()):
                raise ProtocolError("acknowledgement is not valid for the current message state")
            self.db.execute(
                "INSERT INTO hive_v1_acks(ack_id,message_id,node_id,status,content_hash,ack_json,received_at) VALUES(?,?,?,?,?,?,?)",
                (ack["ack_id"], ack["message_id"], node.node_id, ack["status"], content_hash, encoded, timestamp),
            )
            self.db.execute(
                "UPDATE hive_v1_messages SET status=? WHERE message_id=?",
                (target, ack["message_id"]),
            )
            self.db.execute(
                "INSERT INTO hive_v1_audit(event,message_id,actor,detail,at) VALUES(?,?,?,?,?)",
                ("ack_" + ack["status"], ack["message_id"], node.node_id, "signed recipient acknowledgement verified", timestamp),
            )
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise
        return {
            "ack_id": ack["ack_id"], "message_id": ack["message_id"],
            "status": ack["status"], "duplicate": "false"
        }

    @_serialize_db
    def audit_events(self) -> list[dict[str, Any]]:
        return [dict(row) for row in self.db.execute("SELECT * FROM hive_v1_audit ORDER BY id").fetchall()]

    @_serialize_db
    def close(self) -> None:
        self.db.close()
