"""Small database connection adapter for local SQLite and PostgreSQL deployments."""
from __future__ import annotations

import sqlite3
from pathlib import Path
from typing import Any


class PostgresConnection:
    """Psycopg connection exposing the small sqlite-like API used by Hive."""

    def __init__(self, database_url: str):
        try:
            import psycopg
            from psycopg.rows import dict_row
            from psycopg.pq import TransactionStatus
        except ImportError as exc:
            raise RuntimeError(
                "PostgreSQL support requires the pinned psycopg[binary] dependency"
            ) from exc
        self._connection = psycopg.connect(
            database_url,
            autocommit=True,
            row_factory=dict_row,
        )
        self._transaction_status = TransactionStatus

    def execute(self, statement: str, parameters: tuple[Any, ...] = ()):
        statement = statement.replace("BEGIN IMMEDIATE", "BEGIN")
        statement = statement.replace("?", "%s")
        return self._connection.execute(statement, parameters)

    def commit(self) -> None:
        if self._connection.info.transaction_status != self._transaction_status.IDLE:
            self._connection.execute("COMMIT")

    def rollback(self) -> None:
        if self._connection.info.transaction_status != self._transaction_status.IDLE:
            self._connection.execute("ROLLBACK")

    def close(self) -> None:
        self._connection.close()


def connect_database(database: str | Path):
    """Return (connection, is_postgres); SQLite remains the default test adapter."""
    value = str(database)
    if value.startswith(("postgres://", "postgresql://")):
        return PostgresConnection(value), True
    connection = sqlite3.connect(value, check_same_thread=False, timeout=15)
    connection.row_factory = sqlite3.Row
    return connection, False
