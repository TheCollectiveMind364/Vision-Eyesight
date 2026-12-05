# Collective Vision Android — Inventory implementation status

**Status:** Domain foundation added; Android app shell, persistence adapter, UI, barcode scanner, and build verification remain outstanding.

## Implemented in this workstream

- Product model: name, SKU, optional barcode, location, optional description, on-hand count, and optional low-stock threshold.
- Case-insensitive duplicate SKU and barcode validation.
- Explicit stock operations: set on-hand, receive, and deduct.
- Review preview that does not mutate stock.
- Explicit confirmation before applying a stock change.
- Guardrails for negative quantities, over-deduction, integer overflow, stale counts, duplicate movement IDs, missing products, and mismatched locations.
- Append-only movement records with previous/new quantity, delta, location, reason, actor, source, and timestamp.
- A persistence interface so local storage can be implemented without coupling domain logic to Android UI.

## Remaining work before feature parity with the iOS prototype

1. Complete the native Gradle Android project and app shell (the existing Android directory is a source scaffold, not a build-verified app project).
2. Implement durable local persistence and migration-safe serialization; verify data survives process death and device restart.
3. Add product list, create/edit forms, search, low-stock view, and stock-operation review/confirm screens.
4. Add Android barcode scanning using a supported scanner library and runtime camera permission only when scanning is invoked.
5. Add inventory history and a correction/reversal workflow; never erase prior movements.
6. Add automated tests to a configured Gradle test target and run them on CI or Android Studio.
7. Verify the APK on the owner's Android phone.

## Safety and behavior

- Set on-hand, receive, and deduct are distinct operations; a numeric quantity must never be interpreted ambiguously.
- No stock change is applied without explicit confirmation.
- The current domain layer is local-only and has no backend synchronization.
- No camera, barcode, glasses, AI, or network behavior is implemented by these domain files.
- Do not describe this work as a completed or tested Android inventory feature until the Android project builds and the UI, persistence, scanner, and device tests pass.

## Preservation

This work is isolated to apps/collective-vision-android/ on the ai/chatgpt/android-inventory-foundation branch. It does not modify Robbie's iOS project, the separate iOS ChatGPT prototype, Android session-state source, or distribution/Hive-network planning.
