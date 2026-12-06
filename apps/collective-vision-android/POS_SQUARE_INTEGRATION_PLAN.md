# Square POS and vendor delivery integration

## Scope
This POS and vendor-delivery capability is a module of the unified Collective Vision application. Integration must preserve existing Android, iOS, and Hive functionality.

## Square POS
- Square is the first POS provider.
- Planned flow: user taps Connect Square; a secure backend starts Square OAuth; Square returns authorization to that backend; the backend stores refresh/access credentials securely and exposes a scoped app session.
- Mobile apps must never embed Square application secrets or persist raw OAuth access/refresh tokens.
- Import Square catalog first, preview new/changed/duplicate/conflicting items, then require user confirmation before applying.
- Preserve local product IDs and inventory movement history. Store Square catalog object IDs as external references.
- Do not overwrite locally managed stock blindly. Stock sync needs an explicit location mapping and a conflict policy.
- Later: subscribe to Square webhooks for catalog/inventory changes and reconcile periodically.

## Vendor delivery window
- Add a vendor delivery schedule with vendor name, date, delivery window, reference/PO number, notes, tracking URL, and vendor portal URL.
- Links must be HTTPS. Opening a link is user initiated.
- This first model is a manually maintained schedule; it does not claim live vendor ETA data or automatic purchase-order creation.

## Security and rollout
- No credentials in source, app preferences, logs, or repository secrets exposed to client builds.
- Require merchant consent and least-privilege Square scopes.
- Provide disconnect/revoke handling and show last successful sync.
- Live Square authorization/API calls are blocked until a secure backend and Square developer application are configured.
- Test with Square Sandbox before production merchant accounts.
