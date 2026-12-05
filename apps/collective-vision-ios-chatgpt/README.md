# Collective Vision — Independent iOS Port

**Status:** Standalone native SwiftUI prototype authored. GitHub Actions Xcode simulator build and test run [47481263079](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/47481263079) passed.
**Boundary:** This is a separate ChatGPT-owned iOS work area. Robbie's iOS files and the Android project remain unchanged.

## Current prototype

- Native SwiftUI app entry and standalone Xcode project.
- Hive-inspired dark interface with honeycomb styling.
- Owner-approved Vision actions: Open Eyes, Start Vision, Pause Vision, Close Eyes.
- State-aware controls and a provider-neutral session reducer.
- Explicit simulated-device labels. No actual glasses connection, camera stream, capture, recording, audio, uploads, or AI processing is implemented.

## Inventory and deliveries

- Native inventory list with product selection, search, and product editing.
- Explicit Set on hand / Receive / Deduct operations with review and confirmation.
- Local JSON inventory persistence in the app's Application Support directory.
- User-initiated VisionKit barcode scanning on supported iPhones; camera access is only used in the scanning flow.
- Vendor delivery planner with date/time window, PO/reference, notes, HTTPS tracking and vendor links, and local JSON persistence.
- Token-free Square catalog models and preview matching by SKU/barcode. No live Square connection or credentials are included.
- Significant stock changes are held for manager approval; approval policy is configurable (initial defaults: 10 units OR 20%).
- Offline manager PIN fallback uses a PBKDF2 verifier in Keychain, temporary lockout, and a required reason for each decision.
- Approval history records the submitter, local manager label, decision method, quantities, reason, and timestamp. Stale requests cannot change stock.
- Offline PIN approval is device-local and does not verify an organization role or synchronize to other phones. Online account authentication is deferred until Robbie provides the organization's identity-provider details.

## Project layout

- `CollectiveVision/App/` — SwiftUI app entry and tabs.
- `CollectiveVision/Session/` — provider-neutral lifecycle state.
- `CollectiveVision/Vision/` — honeycomb-themed Vision screen and simulated session controls.
- `CollectiveVision/Inventory/` — inventory, approval, PIN vault, barcode scanning, POS preview models, and vendor delivery screen/store.
- `CollectiveVisionTests/` — session lifecycle, inventory safety, persistence, Square preview, and vendor schedule tests.

## Build status and next work

The Xcode project has passed its GitHub Actions iOS simulator build and automated test workflow. Robbie still needs to open `CollectiveVision.xcodeproj` on a Mac for local Xcode/device validation.

**Not yet verified:** physical iPhone barcode scanning, inventory/vendor persistence after force-quit/relaunch on a device, production signing, and distribution. No live glasses integration is implemented.

Next steps:
1. Have Robbie open this independent project in Xcode and perform a local device check.
2. Verify inventory, pending approvals, and vendor delivery retention after force-quit/relaunch.
3. Validate barcode scanning on a supported physical iPhone and confirm camera permission is requested only when scanning.
4. Implement a real glasses adapter only after validating Meta's current official iOS SDK and sample.

A simulated status is not evidence of a real glasses connection.

## Inventory audit trail and corrections

- Confirmed stock changes are retained as an append-only local movement history with before/after quantities, delta, operation, reason, actor, and timestamp.
- Corrections append a linked compensating movement; original entries are never edited or deleted.
- A movement can be reversed once, only while its resulting quantity is still the current product quantity. Stale and duplicate reversals are rejected.
- The inventory reader accepts the previous product-array JSON format and upgrades it on the next save without discarding the existing products.
- Automated Swift tests cover successful reversals, stale movement rejection, duplicate reversal rejection, approval behavior, and persistence round trips.

