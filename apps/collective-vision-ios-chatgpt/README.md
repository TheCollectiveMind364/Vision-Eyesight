# Collective Vision — Independent iOS Port

**Status:** Standalone native SwiftUI prototype authored; Xcode build and simulator tests are still pending.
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

## Project layout

- `CollectiveVision/App/` — SwiftUI app entry and tabs.
- `CollectiveVision/Session/` — provider-neutral lifecycle state.
- `CollectiveVision/Vision/` — honeycomb-themed Vision screen and simulated session controls.
- `CollectiveVision/Inventory/` — inventory, barcode scanning, POS preview models, and vendor delivery screen/store.
- `CollectiveVisionTests/` — session lifecycle, inventory safety, Square preview, and vendor schedule tests.

## Build status and next work

Open `CollectiveVision.xcodeproj` on a Mac in Xcode and select an iPhone simulator. The Xcode project uses synchronized source groups for the app and test folders, so the Swift files are included through those groups.

**Not yet verified:** the project has not been compiled or run in Xcode; simulator tests, physical iPhone barcode scanning, and persistence after force-quit/relaunch remain pending. No production signing or distribution build has been created.

Next steps:
1. Have Robbie build this independent project in Xcode and run the included test suites.
2. Resolve any Swift compiler or deployment-target findings on this PR branch only.
3. Verify inventory and vendor delivery retention after force-quit/relaunch.
4. Validate barcode scanning on a supported physical iPhone and confirm camera permission is requested only when scanning.
5. Implement a real glasses adapter only after validating Meta's current official iOS SDK and sample.

A simulated status is not evidence of a real glasses connection.


### Inventory audit trail and corrections
- Confirmed stock changes are retained as an append-only local movement history with before/after quantities, delta, operation, reason, actor, and timestamp.
- Corrections append a linked compensating movement; original entries are never edited or deleted.
- A movement can be reversed once, only while its resulting quantity is still the current product quantity. Stale and duplicate reversals are rejected.
- The inventory reader accepts the previous product-array JSON format and upgrades it on the next save without discarding the existing products.
- Automated Swift tests cover successful reversals, stale movement rejection, and duplicate reversal rejection. Xcode build and simulator/device verification remain outstanding on a Mac.
