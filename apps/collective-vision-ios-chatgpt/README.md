# Collective Vision — Independent iOS Port

**Status:** Initial native SwiftUI prototype committed for review. Not yet built or run in Xcode.
**Boundary:** This is a separate ChatGPT-owned iOS work area. Robbie's iOS files, the Android project, and all other contributor work remain unchanged.

## Current prototype

- Native SwiftUI app entry and standalone Xcode project.
- Hive-inspired dark interface with a subtle honeycomb background.
- Owner-approved actions: Open Eyes, Start Vision, Pause Vision, Close Eyes.
- State-aware controls and a provider-neutral session reducer.
- Explicit simulated-device labels. No actual glasses, camera frames, capture, recording, audio, uploads, or AI processing are implemented.

## Project layout

- `CollectiveVision/App/` — SwiftUI app entry.
- `CollectiveVision/Session/` — provider-neutral lifecycle state.
- `CollectiveVision/Vision/` — honeycomb-themed Vision screen and simulated session controls.
- `CollectiveVision/Inventory/` — phone-first stock list, explicit set/receive/deduct operations, and confirmation flow using sample in-memory data.
- `CollectiveVisionTests/` — session lifecycle and inventory-operation safety tests.

## Build status and next work

Open `CollectiveVision.xcodeproj` in Xcode and select an iPhone simulator. The project uses the same basic Xcode project settings as the existing iOS shell, but this independent copy has not yet been compiled or simulator-tested.

Next steps:
1. Verify the Xcode project and Swift 6 compilation on macOS.
2. Add lifecycle tests and exercise every control/error path.
3. Implement a real glasses adapter only after validating the current Meta Wearables SDK and its official iOS sample.
4. Keep camera permissions and preview explicitly user-controlled.
5. Port the phone-only inventory workflow as a separate feature, using the repository's inventory requirements and without inventing backend endpoints.

A simulated status is not evidence of a real glasses connection.
