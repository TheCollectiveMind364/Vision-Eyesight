# Render Staging — Authenticated Hive Transport

## Purpose and current deployment

The Render Blueprint defines a **free** Python web service named `collective-hive-staging`. It auto-deploys on commits and checks `/healthz`. The service contains an authenticated Hive v1 message API, but it remains **unprovisioned and fail-closed** until operators configure node identities and bearer tokens through Render environment secrets.

The default SQLite path is `/tmp/hive-staging.sqlite3`. On Render's free service filesystem, this is ephemeral: messages, inbox records, replay protection, and audit rows can be lost when the service restarts or redeploys. This is acceptable only for disposable staging checks. Do not treat the free service as durable storage or production.

## Exposed routes

- `GET /healthz` — public minimal health response.
- `POST /v1/messages` — accepts a signed v1 envelope. Requires the sender's bearer token and independently verifies schema, Ed25519 signature, payload hash, tenant, scope, expiry, policy revision, and message-ID idempotency.
- `GET /v1/nodes/{node_id}/inbox` — requires that recipient node's own bearer token and returns only messages addressed to that node.

Interactive API documentation, OpenAPI, enrollment, approval, revoke, admin, and data-export endpoints are disabled/not exposed. The service returns 503 for transport routes when node provisioning is absent or invalid.

## Provisioning boundary

Operators must provision both environment variables out-of-band:

- `HIVE_NODES_JSON`: JSON array of approved node IDs, tenant IDs, allowed capabilities, and Ed25519 public keys only.
- `HIVE_NODE_TOKENS_JSON`: JSON object mapping each node ID to a unique random bearer token of at least 32 characters.

Private signing keys remain with the nodes. Never commit keys or bearer tokens to Git or send them in chat. Start with disposable synthetic staging identities. Do not reuse credentials from other apps.

## Free-tier persistence limitation

No persistent disk or PostgreSQL resource is defined in `render.yaml`. The free service's `/tmp` SQLite database is disposable. To test restart-safe inbox/replay behavior later, use an approved persistent database and set `HIVE_DATABASE_PATH` only when a mounted persistent disk exists, or configure an approved managed PostgreSQL connection. Do not upgrade Render or create paid resources without explicit owner approval.

The existing `DurableDeliveryQueue` is a separate transport-agnostic SQLite outbox component; it is not yet wired into the HTTP service's delivery/acknowledgement lifecycle.

## Verification boundary

Automated tests use generated throwaway keys, fake bearer tokens, and in-memory SQLite. They validate protocol and API behavior inside the test process. They do not prove that two external nodes or physical devices are connected, and they do not prove durable persistence on Render's free plan.

A production deployment still requires persistent storage, TLS/mTLS policy, token rotation/revocation, rate and body-size limits, signed acknowledgements, monitoring, backup/recovery, and operator acceptance testing.
