"""Versioned, additive Hive database schema migrations."""
from __future__ import annotations

from datetime import datetime, timezone


LATEST_SCHEMA_VERSION = 1


def apply_migrations(db, *, is_postgres: bool) -> int:
    """Apply idempotent schema migrations without dropping or rewriting data."""
    db.execute(
        """CREATE TABLE IF NOT EXISTS hive_schema_migrations (
            version INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            applied_at TEXT NOT NULL
        )"""
    )
    db.commit()

    db.execute("BEGIN IMMEDIATE")
    try:
        rows = db.execute("SELECT version FROM hive_schema_migrations").fetchall()
        applied = {row["version"] for row in rows}

        if 1 not in applied:
            audit_id_type = "BIGSERIAL PRIMARY KEY" if is_postgres else "INTEGER PRIMARY KEY AUTOINCREMENT"
            db.execute(
                """CREATE TABLE IF NOT EXISTS hive_v1_nodes (
                    node_id TEXT PRIMARY KEY,
                    tenant_id TEXT NOT NULL,
                    capabilities_json TEXT NOT NULL,
                    public_key_b64 TEXT NOT NULL,
                    key_fingerprint TEXT NOT NULL,
                    role TEXT NOT NULL,
                    status TEXT NOT NULL,
                    approved_at TEXT,
                    revoked_at TEXT,
                    last_seen_at TEXT
                )"""
            )
            db.execute(
                """CREATE TABLE IF NOT EXISTS hive_v1_messages (
                    message_id TEXT PRIMARY KEY,
                    content_hash TEXT NOT NULL,
                    sender TEXT NOT NULL,
                    recipient TEXT NOT NULL,
                    tenant_id TEXT NOT NULL,
                    status TEXT NOT NULL,
                    envelope_json TEXT NOT NULL,
                    received_at TEXT NOT NULL
                )"""
            )
            db.execute(
                f"""CREATE TABLE IF NOT EXISTS hive_v1_audit (
                    id {audit_id_type},
                    event TEXT NOT NULL,
                    message_id TEXT,
                    actor TEXT,
                    detail TEXT NOT NULL,
                    at TEXT NOT NULL
                )"""
            )
            db.execute(
                """CREATE TABLE IF NOT EXISTS hive_v1_acks (
                    ack_id TEXT PRIMARY KEY,
                    message_id TEXT NOT NULL,
                    node_id TEXT NOT NULL,
                    status TEXT NOT NULL,
                    content_hash TEXT NOT NULL,
                    ack_json TEXT NOT NULL,
                    received_at TEXT NOT NULL
                )"""
            )
            db.execute(
                "CREATE UNIQUE INDEX IF NOT EXISTS hive_v1_one_primary_per_tenant "
                "ON hive_v1_nodes(tenant_id) WHERE role='primary_admin'"
            )
            db.execute(
                "INSERT INTO hive_schema_migrations(version,name,applied_at) VALUES(?,?,?) "
                "ON CONFLICT(version) DO NOTHING",
                (1, "initial_hive_protocol_and_registry", datetime.now(timezone.utc).isoformat()),
            )
        db.commit()
    except Exception:
        db.rollback()
        raise
    return LATEST_SCHEMA_VERSION
