# Collective Vision Android — Inventory implementation status

**Status:** Phone-first inventory screen and user-initiated barcode scan flow authored; automated build is in progress and device verification remains pending.

## Implemented

- Product model: name, SKU, optional barcode, location, optional description, on-hand count, and optional low-stock threshold.
- Case-insensitive duplicate SKU and barcode validation.
- Explicit Set on hand / Receive / Deduct operations.
- Review preview that does not mutate stock, followed by explicit confirmation.
- Guardrails for negative quantities, over-deduction, integer overflow, stale counts, duplicate movement IDs, missing products, and mismatched locations.
- Append-only movement records with before/after quantities, delta, location, reason, actor, source, and timestamp.
- Android SharedPreferences JSON snapshot adapter with synchronous commit and non-destructive load failure behavior.
- Initial native Activity screen: product list, search across name/SKU/barcode/location/description, add/edit form, low-stock threshold display, stock adjustment review/confirm, and recent movement history.
- Initial Gradle Android application configuration and launcher manifest.
- User-initiated Google Play services Code Scanner integration for common retail barcode formats; scanning cancellation is harmless, and matched barcodes filter the product list while unknown barcodes prefill a new-product form.
- Kotlin unit test cases for stock semantics, confirmation, duplicate movement IDs, stale data, over-deduction, overflow, and duplicate identifiers.

## Not yet implemented or verified

1. The Gradle project has been authored but has **not yet been built**; no Gradle wrapper is included yet.
2. Unit tests have been authored but have **not yet been run**.
3. Local persistence has not yet been verified across process death or device restart.
4. Barcode scanning code is implemented but awaits build verification and on-device testing; Google Play services availability is required.
5. Product deletion/archive and correction/reversal workflows are not yet implemented.
6. No APK has been built, installed, or tested on the owner's phone.
7. The current store is local-only and uses app-private SharedPreferences; encryption and account/device sync are not implemented.

## Safety and behavior

- Set on-hand, receive, and deduct are distinct operations; quantities are never interpreted ambiguously.
- No stock change is applied without explicit confirmation.
- The inventory screen does not request CAMERA permission; the scanner is launched only after the user taps Scan and is handled by Google Play services. It does not start glasses or network synchronization.
- No backend synchronization or AI behavior is included.

## Preservation

This work is isolated to apps/collective-vision-android/ on ai/chatgpt/android-inventory-foundation. Robbie's existing iOS folder, the separate iOS ChatGPT prototype, and the original Android session-state source are untouched.