# Collective Vision Android — Inventory implementation status

**Status:** The Android inventory module has a previously passing CI build on its original PR head (run [47480948105](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/47480948105)). That historical result does not verify the current unified main branch. Physical-device installation and persistence checks remain pending.

## Implemented

- Product model: name, SKU, optional barcode, location, optional description, on-hand count, and optional low-stock threshold.
- Case-insensitive duplicate SKU and barcode validation.
- Explicit Set on hand / Receive / Deduct operations with preview and explicit confirmation.
- Guardrails for negative quantities, over-deduction, integer overflow, stale counts, duplicate movement IDs, missing products, and mismatched locations.
- Append-only movement records with before/after quantities, delta, location, reason, actor, source, and timestamp.
- App-private SharedPreferences JSON persistence with synchronous commit and non-destructive load-failure behavior.
- Native phone UI: product list, search, add/edit, low-stock threshold, stock adjustment review/confirm, recent movement history, vendor delivery schedule, and Square setup placeholder.
- User-initiated Google Play services Code Scanner for common retail formats. A matched barcode filters the product list; an unknown barcode pre-fills a new-product form. Cancellation does not change inventory.
- Product archive/restore controls. Archived products are hidden from active stock work but retain quantities and movement history.
- Significant stock changes are held as pending approval; default policy is 10 units OR 20% variance and can be configured.
- Offline manager PIN enrollment/approval, encrypted Android Keystore-backed verifier, PBKDF2, temporary lockout, required decision reason, stale-count protection, and local approval history.
- Token-free Square catalog import preview models and SKU/barcode conflict detection. This is not a live Square connection.
- Vendor delivery schedule with local persistence and HTTPS-only tracking/vendor links.

## Verification

- GitHub Actions run [47480948105](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/47480948105): **unit tests passed; debug APK assembly passed; artifact upload passed**.
- The artifact is a debug/test APK, not a production-signed release.
- No claim is made that this build has been installed or tested on the owner's Motorola phone.
- Barcode scanning compiles as part of the successful build but still needs on-device validation and Google Play services availability.
- Persistence is implemented but still needs a process-death/relaunch check on a physical device.

## Manager identity boundary

The offline PIN proves knowledge of a PIN enrolled on this device; the manager identifier is a locally supplied label, not verified company identity. Offline decisions are device-local and do not synchronize across phones. Online account authentication is intentionally deferred until the organization selects an identity provider and the owner approves backend deployment and the role model. Do not treat the PIN as enterprise authentication.

## Remaining work

1. Install the CI artifact only after confirming package ID and signing-certificate compatibility with any existing installation.
2. Verify inventory, pending approvals, approval history, and vendor schedule persistence after force-stop/relaunch.
3. Validate barcode scanning on the owner's device.
4. Evaluate encrypted local storage and account/device sync before business deployment.
5. Keep Square read-only until a secure backend, OAuth, merchant consent, and per-item confirmation are implemented.

## Safety and boundaries

- The inventory screen does not request CAMERA permission; scanning is user-initiated and delegated to Google Play services.
- No stock change is applied without explicit confirmation and required manager approval when thresholds are met.
- No Square credentials, OAuth tokens, or secrets are stored in the app or repository.
- No live Square connection, backend synchronization, or AI behavior is included.
- This inventory module belongs to the unified Collective Vision application and must be integrated with the glasses/DAT and Hive modules without removing existing functionality.
