# Authenticated Hive staging transport — 2026-12-05

## Scope and safety

This change adds an authenticated HTTP transport to the separate Hive staging service. It does not connect Robbie's application, repositories, databases, accounts, or credentials. It does not expose a node-enrollment or administrative endpoint, and it does not merge into `main`.

## Endpoints

- `GET /healthz`: public minimal health response.
- `POST /v1/messages`: accepts a signed v1 envelope. Requires the sender's per-node bearer token and then independently verifies the Ed25519 signature, schema, hash, tenant, scope, expiry, policy revision, and message-ID replay rules.
- `GET /v1/nodes/{node_id}/inbox`: requires that recipient node's own bearer token. It returns only messages addressed to that node.

Interactive API documentation is disabled. There are no public enrollment, approval, revoke, admin, or data-export endpoints.

## Out-of-band provisioning

The service remains fail-closed until operators provision both environment variables:

- `HIVE_NODES_JSON`: JSON array of node IDs, tenant IDs, allowed capabilities, and Ed25519 public keys only.
- `HIVE_NODE_TOKENS_JSON`: JSON object mapping each node ID to a unique random bearer token of at least 32 characters.

Private signing keys must stay on their respective nodes. Bearer tokens must be generated and delivered through a secure secret manager/dashboard channel, never committed to Git or sent in chat. Do not reuse tokens or keys from other applications. Provision two explicitly approved synthetic test nodes only at first.

The process refuses incomplete/mismatched node-token configuration. No default identities or credentials are created.

## Persistence and deployment

The default database path is `/var/data/hive-staging.sqlite3`. A persistent Render disk must be explicitly attached and mounted at `/var/data` before relying on inbox durability or replay protection across restarts. Without that disk, configure a suitable persistent database before any operational use. Do not connect production or Robbie business data.

## Test boundary

Automated tests use generated throwaway Ed25519 identities, fake bearer tokens, and in-memory SQLite. They demonstrate an HTTP ping submission and authenticated inbox read within the test process; they do not prove an external deployed node can connect. A real network test requires operator-created staging secrets, a verified persistent store, and two independently controlled staging nodes.
