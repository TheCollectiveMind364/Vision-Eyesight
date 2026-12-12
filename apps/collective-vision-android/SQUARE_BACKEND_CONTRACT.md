# Square POS bridge — implementation contract

## Current status
The mobile projects contain Square connection-state and catalog-import preview models. They do not yet connect to Square. There is intentionally no client-side Square secret, seller token, or direct OAuth token exchange.

## Required backend
Deploy a trusted HTTPS service before enabling Connect Square. The service must:
- Own the Square application ID/secret and seller OAuth access/refresh tokens.
- Create high-entropy, short-lived, single-use OAuth state values and validate state on callback.
- Use Square's authorization-code flow and least-privilege read scopes for the first milestone: MERCHANT_PROFILE_READ, ITEMS_READ, and INVENTORY_READ.
- Encrypt seller tokens at rest, restrict access by authenticated Collective Vision user/business, rotate/refresh tokens, and support disconnect/revoke.
- Never log authorization codes, access tokens, refresh tokens, or client secrets.
- Expose app-scoped endpoints:
  - GET /v1/pos/square/connect — returns a backend-generated authorization URL.
  - GET /v1/pos/square/callback — validates state, exchanges the code server-side, stores tokens, and redirects to the app.
  - GET /v1/pos/square/status — connection and merchant/location summary, no secrets.
  - GET /v1/pos/square/catalog/preview?location_id=... — returns catalog variations and available counts for review.
  - POST /v1/pos/square/catalog/import — applies only user-confirmed decisions, with idempotency keys and an audit trail.
  - POST /v1/pos/square/disconnect — revokes/disconnects and deletes server-side credentials.
- Enforce HTTPS, authenticated app sessions, CSRF/state protection, rate limits, input validation, audit logs, and tenant isolation.

## Import behavior
1. Fetch Square catalog variations and inventory counts by selected location.
2. Match local products by normalized SKU, then barcode. If both point to different products, mark the row as conflict.
3. Show create/update/unchanged/conflict counts and a per-item review.
4. Never change stock until the user confirms. Never silently overwrite local stock.
5. Keep the Square variation ID and location ID as external references; retain local product IDs and stock movement history.
6. Start read-only. Bidirectional stock writes, webhook subscriptions, and automatic sync are separate milestones requiring an explicit conflict policy.

## Blocking setup
A project owner must create a Square Developer application, configure Sandbox and production redirect URLs, choose a backend host and persistent encrypted token store, and provide deployment secrets directly to that host's secret manager. Do not put secrets in this repository or either mobile app.
