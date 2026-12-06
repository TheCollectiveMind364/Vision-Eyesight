# Ember service and data boundaries

## Phase 1 — isolated foundation

Ember has its own folder, specifications, approved public knowledge, and future service boundary. No application integration is enabled.

## Phase 2 — website assistant (future)

If a live website conversation feature is approved, it should call a dedicated Ember backend. Provider credentials stay server-side. The browser receives only a narrowly scoped public endpoint. Add rate limits, abuse protection, logging minimization, and a clear privacy notice before launch.

## Phase 3 — app integration (not authorized by this change)

Mobile integration is out of scope. Do not add Ember SDKs, endpoints, permissions, database tables, build dependencies, or app-side code now.

Any later app integration must be separately planned and approved, with explicit data contracts and access scopes. Default to no access to app data.

## Data separation rules

- Ember-owned data belongs under an independently managed Ember service/storage boundary.
- Do not copy app data into Ember.
- Do not point Ember at existing app databases.
- Do not reuse app credentials or secrets.
- Do not commit secrets, personal data, conversation exports, or production logs.
- Define consent, retention, deletion, encryption, and access controls before storing visitor conversations.
- Keep development, staging, and production resources separate.

## Deployment

No AI provider, model endpoint, vector database, analytics service, or external data connector is configured by this repository scaffold.
