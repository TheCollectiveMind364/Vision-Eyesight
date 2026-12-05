# Collective Vision Android — Inventory implementation status

**Status:** The standalone Android inventory app has passed its GitHub Actions unit-test and debug-APK build workflow. The APK artifact was uploaded by workflow run [47476119583](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/47476119583). Physical-device installation and persistence checks remain pending.

## Implemented

- Product model: name, SKU, optional barcode, location, optional description, on-hand count, and optional low-stock threshold.
- Case-insensitive duplicate SKU and barcode validation.
- Explicit Set on hand / Receive / Deduct operations with preview and explicit confirmation.
- Guardrails for negative quantities, over-deduction, integer overflow, stale counts, duplicate movement IDs, missing products, and mismatched locations.
- Append-only movement records with before/after quantities, delta, location, reason, actor, source, and timestamp.
- App-private SharedPreferences JSON persistence with synchronous commit and non-destructive load-failure behavior.
- Native phone UI: product list, search, add/edit, low-stock threshold, stock adjustment review/confirm, recent movement history, vendor delivery schedule, and Square setup placeholder.
- User-initiated Google Play services Code Scanner for common retail formats. A matched barcode filters the product list; an unknown barcode pre-fills a new-product form. Cancellation does not change inventory.
- Product archive/restore controls. Archived products are hidden from active stock work but retain their quantities and full movement history; older saved records default to active when the optional archive field is absent.
- Token-free Square catalog import preview models and SKU/barcode conflict detection. This is not a live Square connection.
- Vendor delivery schedule with local persistence and HTTPS-only tracking/vendor links.
- Kotlin unit tests for inventory semantics, confirmation, duplicate movement IDs, stale data, over-deduction, overflow, duplicate identifiers, Square preview, and HTTPS link validation.

## Verification

- GitHub Actions run [47476119583](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/47476119583): **unit tests passed; debug APK assembly passed; artifact upload passed**.
- The artifact is a debug/test APK, not a production-signed release.
- No claim is made that this build has been installed or tested on the owner's Motorola phone.
- Barcode scanning compiles as part of the successful build but still needs on-device validation and Google Play services availability.
- Persistence is implemented but still needs a process-death/relaunch check on a physical device.

## Remaining work

1. Install the CI artifact only after confirming package ID and signing-certificate compatibility with any existing installation.
2. Verify inventory and vendor schedule persistence after force-stop/relaunch.
3. Add an audited correction/reversal workflow for stock movements.
4. Evaluate encrypted local storage and account/device sync before business deployment.
5. Validate barcode scanning on the owner's device.
6. Keep Square read-only until a secure backend, OAuth, merchant consent, and per-item confirmation are implemented.

## Safety and boundaries

- The inventory screen does not request CAMERA permission; scanning is user-initiated and delegated to Google Play services.
- No stock change is applied without explicit confirmation.
- No Square credentials, OAuth tokens, or secrets are stored in the app or repository.
- No live Square connection, backend synchronization, or AI behavior is included.
- This work is isolated to `apps/collective-vision-android/` on `ai/chatgpt/android-inventory-foundation`. Robbie's iOS project and the separate iOS ChatGPT prototype are untouched.
