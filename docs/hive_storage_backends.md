# Hive storage backends

The Hive service supports two database backends through the same protocol and registry interfaces.

## Local and disposable staging

- SQLite is the default backend.
- If no database environment variable is set, the service uses `/tmp/hive-staging.sqlite3`.
- `/tmp` on the current Render free web service is ephemeral. A restart or redeploy can erase that database.
- SQLite is suitable for local development and synthetic CI tests, not a durable production record store on the current Render configuration.

## PostgreSQL

Set the Render environment variable `HIVE_DATABASE_URL` to the PostgreSQL connection URL only after an owner-approved database has been provisioned. Use the provider's private/internal connection URL where available. Keep the value in Render's secret environment settings; never commit it to this repository or paste it into chat.

The service also accepts `HIVE_DATABASE_PATH` for a SQLite file path. `HIVE_DATABASE_URL` takes precedence when both are present.

## Schema and verification

- The migration ledger is stored in `hive_schema_migrations`.
- Migrations are additive and idempotent; they do not drop existing Hive data.
- PostgreSQL CI uses a temporary PostgreSQL 16 service and synthetic test data.
- Before production cutover, complete a real backup/restore rehearsal, verify the migration ledger, run synthetic two-node delivery and acknowledgement tests, and confirm the service survives a restart with records intact.

## Current boundary

This document describes supported configuration; it does not mean a PostgreSQL instance has been created or connected. The Render blueprint remains on its existing free web-service plan. No paid infrastructure, production database, deployment, or environment setting is changed by this repository work.
