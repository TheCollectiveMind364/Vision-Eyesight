# Render Staging Deployment — Health-Only Phase

## Purpose

This Blueprint creates a free, stateless Render web service to verify that the
Collective Hive Python package can build, start, and pass an HTTP health check.
It is intentionally **not** a connected Hive gateway.

## What it exposes

- `GET /healthz` — returns a minimal service health response.
- Interactive API documentation and OpenAPI schema are disabled.
- No node enrollment, registration approval, message routing, queue access,
  acknowledgements, administrative endpoints, or business-data operations.

The web service is internet-reachable so Render can provide its normal
`onrender.com` endpoint and HTTP health checks. The only application route is
the non-sensitive health response. Do not send private data or node credentials
to this service.

## Render Blueprint

The repository-root `render.yaml` defines a free Python web service,
installs the pinned Hive dependencies, starts Uvicorn on Render's supplied
`PORT`, checks `/healthz`, and disables automatic deployments. It defines no
database, persistent disk, secrets, or custom domain.

## Dashboard steps

1. In Render, choose **New** → **Blueprint**.
2. Select the connected GitHub repository
   `TheCollectiveMind364/Vision-Eyesight`.
3. Select branch `ai/chatgpt/hive-render-staging` (the branch containing this
   Blueprint).
4. Review the Blueprint before applying it. Confirm the only resource is
   `collective-hive-staging` on the **Free** plan.
5. Apply only if the displayed resources and plan match this document.
6. After the first deploy succeeds, open the service URL with
   `/healthz`; expected JSON is:
   `{"status":"ok","service":"collective-hive-staging"}`.

Do not add a database or upgrade to a paid plan during this phase.

## Not yet implemented

A real multi-node service still requires a reviewed API contract, persistent
node enrollment and revocation, production key custody/rotation, PostgreSQL
storage, authenticated TLS transport, request limits, signed remote
acknowledgements, operational logging/monitoring, backup and recovery, and
app-side connection settings. The existing simulator and SQLite delivery
queue are not yet a production network backend.

The current message-envelope schema and simulator envelope shape also need a
single reconciled contract before any message endpoint is exposed. Keep this
staging shell health-only until those items are implemented and tested.

No Robbie project or source is involved.
