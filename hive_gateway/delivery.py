"""Transport-agnostic outbox for canonical Hive v1 messages.

The queue persists outbound envelopes and retries delivery through a caller-
provided transport adapter. New v1 envelopes use recipient_node_id. The old
recipient field is accepted only as an explicit legacy compatibility input.
"""
import json
import sqlite3
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Callable


class DeliveryError(Exception):
    """A delivery queue operation was rejected."""


def _utc(value: datetime | None = None) -> datetime:
    value = value or datetime.now(timezone.utc)
    if value.tzinfo is None:
        raise ValueError("delivery times must be timezone-aware")
    return value.astimezone(timezone.utc)


def _iso(value: datetime) -> str:
    return _utc(value).isoformat()


class DurableDeliveryQueue:
    """SQLite outbox with leases, bounded exponential retry, and dead letters."""

    def __init__(
        self,
        database: str | Path = ":memory:",
        *,
        max_attempts: int = 8,
        base_retry_seconds: int = 2,
        max_retry_seconds: int = 300,
        lease_seconds: int = 45,
    ):
        if max_attempts < 1 or base_retry_seconds < 1 or max_retry_seconds < 1 or lease_seconds < 1:
            raise ValueError("retry and lease limits must be positive")
        self.max_attempts = max_attempts
        self.base_retry_seconds = base_retry_seconds
        self.max_retry_seconds = max_retry_seconds
        self.lease_seconds = lease_seconds
        self.db = sqlite3.connect(str(database), timeout=10)
        self.db.row_factory = sqlite3.Row
        self.db.execute("""
            CREATE TABLE IF NOT EXISTS hive_outbox (
                delivery_id TEXT PRIMARY KEY,
                recipient TEXT NOT NULL,
                envelope_json TEXT NOT NULL,
                status TEXT NOT NULL,
                attempts INTEGER NOT NULL DEFAULT 0,
                next_attempt_at TEXT NOT NULL,
                lease_until TEXT,
                last_error TEXT,
                created_at TEXT NOT NULL,
                delivered_at TEXT
            )
        """)
        self.db.execute("CREATE INDEX IF NOT EXISTS idx_hive_outbox_due ON hive_outbox(status,next_attempt_at)")
        self.db.commit()

    @staticmethod
    def _recipient_node_id(envelope: dict[str, Any]) -> str:
        """Resolve canonical v1 routing, with a bounded legacy input adapter."""
        canonical = envelope.get("recipient_node_id")
        legacy = envelope.get("recipient")
        if canonical is not None and legacy is not None and canonical != legacy:
            raise DeliveryError("canonical and legacy recipient fields conflict")
        recipient = canonical if canonical is not None else legacy
        if not isinstance(recipient, str) or not recipient.strip():
            raise DeliveryError("envelope requires a non-empty recipient_node_id")
        return recipient

    def enqueue(self, envelope: dict[str, Any], *, now: datetime | None = None) -> dict[str, str]:
        if not isinstance(envelope, dict):
            raise DeliveryError("envelope must be an object")
        delivery_id = envelope.get("message_id")
        if not isinstance(delivery_id, str) or not delivery_id.strip():
            raise DeliveryError("envelope requires a non-empty message_id")
        recipient_node_id = self._recipient_node_id(envelope)
        encoded = json.dumps(envelope, sort_keys=True, separators=(",", ":"))
        timestamp = _iso(_utc(now))
        existing = self.db.execute(
            "SELECT envelope_json,status FROM hive_outbox WHERE delivery_id=?", (delivery_id,)
        ).fetchone()
        if existing:
            if existing["envelope_json"] != encoded:
                raise DeliveryError("delivery ID already exists with different content")
            return {"delivery_id": delivery_id, "status": existing["status"], "duplicate": "true"}
        self.db.execute(
            """INSERT INTO hive_outbox
               (delivery_id,recipient,envelope_json,status,attempts,next_attempt_at,created_at)
               VALUES(?,?,?,'queued',0,?,?)""",
            (delivery_id, recipient_node_id, encoded, timestamp, timestamp),
        )
        self.db.commit()
        return {"delivery_id": delivery_id, "status": "queued", "duplicate": "false"}

    def claim_due(self, *, now: datetime | None = None) -> dict[str, Any] | None:
        current = _utc(now)
        current_s = _iso(current)
        lease_s = _iso(current + timedelta(seconds=self.lease_seconds))
        self.db.execute("BEGIN IMMEDIATE")
        try:
            row = self.db.execute(
                """SELECT * FROM hive_outbox
                   WHERE (status='queued' AND next_attempt_at<=?)
                      OR (status='in_flight' AND lease_until<=?)
                   ORDER BY next_attempt_at,created_at LIMIT 1""",
                (current_s, current_s),
            ).fetchone()
            if row is None:
                self.db.commit()
                return None
            envelope = json.loads(row["envelope_json"])
            expiry = envelope.get("expires_at")
            if expiry:
                try:
                    expires_at = datetime.fromisoformat(expiry.replace("Z", "+00:00"))
                    if expires_at.tzinfo is None or _utc(expires_at) <= current:
                        self.db.execute(
                            "UPDATE hive_outbox SET status='expired',lease_until=NULL,last_error=? WHERE delivery_id=?",
                            ("message expired before delivery", row["delivery_id"]),
                        )
                        self.db.commit()
                        return None
                except (AttributeError, TypeError, ValueError):
                    self.db.execute(
                        "UPDATE hive_outbox SET status='dead_letter',lease_until=NULL,last_error=? WHERE delivery_id=?",
                        ("invalid expires_at timestamp", row["delivery_id"]),
                    )
                    self.db.commit()
                    return None
            attempts = row["attempts"] + 1
            self.db.execute(
                """UPDATE hive_outbox SET status='in_flight',attempts=?,lease_until=?
                   WHERE delivery_id=?""",
                (attempts, lease_s, row["delivery_id"]),
            )
            self.db.commit()
            return {
                "delivery_id": row["delivery_id"],
                "recipient_node_id": row["recipient"],
                "envelope": envelope,
                "attempts": attempts,
                "lease_until": lease_s,
            }
        except Exception:
            self.db.rollback()
            raise

    def mark_delivered(self, delivery_id: str, *, now: datetime | None = None) -> None:
        cursor = self.db.execute(
            """UPDATE hive_outbox SET status='delivered',delivered_at=?,lease_until=NULL,last_error=NULL
               WHERE delivery_id=? AND status='in_flight'""",
            (_iso(_utc(now)), delivery_id),
        )
        self.db.commit()
        if cursor.rowcount != 1:
            raise DeliveryError("delivery is not currently leased")

    def mark_failed(
        self, delivery_id: str, error: str, *, now: datetime | None = None
    ) -> dict[str, str]:
        row = self.db.execute(
            "SELECT attempts,status FROM hive_outbox WHERE delivery_id=?", (delivery_id,)
        ).fetchone()
        if row is None or row["status"] != "in_flight":
            raise DeliveryError("delivery is not currently leased")
        current = _utc(now)
        attempts = row["attempts"]
        if attempts >= self.max_attempts:
            status, next_at = "dead_letter", _iso(current)
        else:
            delay = min(self.base_retry_seconds * (2 ** (attempts - 1)), self.max_retry_seconds)
            status, next_at = "queued", _iso(current + timedelta(seconds=delay))
        self.db.execute(
            """UPDATE hive_outbox SET status=?,next_attempt_at=?,lease_until=NULL,last_error=?
               WHERE delivery_id=?""",
            (status, next_at, str(error)[:1000], delivery_id),
        )
        self.db.commit()
        return {"delivery_id": delivery_id, "status": status, "next_attempt_at": next_at}

    def deliver_once(
        self,
        send: Callable[[str, dict[str, Any]], Any],
        *,
        now: datetime | None = None,
    ) -> dict[str, str] | None:
        """Attempt one due item. The adapter must raise on transport failure."""
        item = self.claim_due(now=now)
        if item is None:
            return None
        try:
            send(item["recipient_node_id"], item["envelope"])
        except Exception as exc:
            return self.mark_failed(item["delivery_id"], str(exc), now=now)
        self.mark_delivered(item["delivery_id"], now=now)
        return {"delivery_id": item["delivery_id"], "status": "delivered"}

    def get(self, delivery_id: str) -> dict[str, Any] | None:
        row = self.db.execute("SELECT * FROM hive_outbox WHERE delivery_id=?", (delivery_id,)).fetchone()
        return dict(row) if row else None

    def close(self) -> None:
        self.db.close()
