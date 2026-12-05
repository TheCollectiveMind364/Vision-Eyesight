# Square POS integration — independent iOS prototype

## Scope of this milestone

Square is the first POS provider. The mobile client has token-free Square catalog, location, and inventory-count transfer models plus a deterministic import-preview mapper. The mapper matches by SKU and barcode, creates no records by itself, and flags collisions for manual review.

This is not yet a live Square connection. No OAuth callback service, server token vault, webhook endpoint, or Square API client exists in this repository. Do not place Square credentials in the app, source control, local preferences, or chat.

## Planned seller flow

1. Owner taps Connect Square in Collective Vision.
2. App opens an HTTPS onboarding URL owned by our backend.
3. Backend starts Square OAuth with ITEMS_READ, INVENTORY_READ, and MERCHANT_PROFILE_READ only for the initial read-only import milestone.
4. Seller reviews and approves permissions at Square. Backend validates OAuth state, exchanges the one-time code, and stores access/refresh tokens in a server-side secret store.
5. Backend fetches locations, catalog item variations, and location-specific inventory counts.
6. App receives normalized, paginated import data from our backend.
7. App previews creates, matches, and identity conflicts and asks the user to approve import. No silent stock overwrite.
8. Backend processes catalog.version.updated and inventory.count.updated webhooks, verifies signatures, deduplicates event IDs, and queues refreshes. App refreshes from the backend on demand or foreground.

## Data and safety rules

- Square CatalogItemVariation is the inventory identity, not just the parent item.
- Quantities are location-specific. Never combine two Square locations into one stock count.
- Preserve Square variation ID, item ID, and location ID as external mapping identifiers in the eventual persistence schema.
- A matching SKU/barcode is a suggestion, not permission to overwrite local product name, barcode, location, or on-hand quantity.
- Conflicting SKU/barcode matches require manual resolution; an unknown SKU falls back to Square variation ID only as a stable external identity.
- Initial milestone is read-only. No stock adjustments are sent to Square.
- Future write-back must be a separate explicit action, show location and before/after values, use Square idempotency keys, and retain a local audit movement.
- Revoke/disconnect must revoke or delete stored tokens and stop sync. Handle Square authorization-revoked events.
- Network failure must never erase local inventory.

## Backend endpoints to implement

- GET /integrations/square/connect — create OAuth state and redirect to Square.
- GET /integrations/square/callback — validate state, exchange code, store tokens server-side.
- GET /integrations/square/status — merchant, locations, permission state, sync timestamps (never tokens).
- POST /integrations/square/sync/catalog — fetch and normalize catalog variations.
- POST /integrations/square/sync/inventory — fetch location-specific counts.
- POST /webhooks/square — verify Square signature, deduplicate event IDs, enqueue sync.
- POST /integrations/square/disconnect — revoke/delete credentials and mark disconnected.

The mobile app should call only our authenticated backend, never Square OAuth token endpoints directly with an application secret.

## Square references

- OAuth flow: https://developer.squareup.com/docs/oauth-api/overview
- Permissions: https://developer.squareup.com/docs/oauth-api/square-permissions
- Catalog API: https://developer.squareup.com/docs/catalog-api/what-it-does
- Inventory webhooks: https://developer.squareup.com/docs/inventory-api/webhooks
