# Collective Vision — iOS app

**Status:** The existing SwiftUI app now includes local inventory, management approvals, barcode scanning, POS preview models, and vendor delivery planning. The glasses adapter remains simulated; Meta's SDK is not added yet, and no physical glasses have been connected.
**Added by:** Claude (Claude Code), December 1, 2026, branch `ai/claude/ios-collective-vision`
**Platform decision:** iOS first, per `docs/ios_dat_setup.md` (Robert has the glasses and an iPhone). The Android track in `apps/collective-vision-android/` stays active.

## What works today

- The approved first screen from `apps/collective-vision-android/FIRST_SCREEN_UI_SPEC.md`: **Collective Vision**, *Powered by The Hive*, with **Open Eyes**, **Start Vision**, **Pause Vision** and **Close Eyes**.
- Buttons enable only when their step is allowed. The screen changes only after the device side confirms each step.
- Camera status is always shown in words plus a LIVE badge, not by color alone. Pause stops frames; it doesn't just hide them.
- Close Eyes tears down in order (stop preview → end session → disconnect). If teardown fails it shows an error, never a false "Disconnected", and a retry resumes where it stopped.
- Five-tab app layout: **Vision** (simulated glasses), **Count** (local inventory and manager approvals), **Purchases** (planned), **Deliveries** (local vendor schedule), and **Review** (planned).

## How it's organized

| Path | What it is |
|---|---|
| `CollectiveVision/Session/VisionSessionState.swift` | Session states and reducer. Same rules as the Android Kotlin reducer. |
| `CollectiveVision/Device/GlassesAdapter.swift` | The one boundary between the app and any glasses. |
| `CollectiveVision/Device/MockGlassesAdapter.swift` | Simulated glasses with a moving test pattern labeled "SIMULATED GLASSES". |
| `CollectiveVision/Vision/` | First screen and its view model. |
| `CollectiveVision/Inventory/` | Local inventory, manager approvals, barcode scanner, POS preview, and vendor delivery planning. |
| `CollectiveVision/App/` | App entry, tab layout, placeholder screens. |
| `CollectiveVisionTests/` | 13 tests covering the reducer and the spec's acceptance checks. |

Files added inside these folders are picked up by Xcode automatically.

## Run it

Open `CollectiveVision.xcodeproj` in Xcode, choose an iPhone simulator, and press Run. Or from Terminal:

```bash
xcodebuild test -project CollectiveVision.xcodeproj -scheme CollectiveVision -destination 'platform=iOS Simulator,name=iPhone 17'
```

Verified December 1, 2026: Xcode 27.2, iOS 27.2 simulator (iPhone 17), all 13 tests passed. Open Eyes → Start Vision → Close Eyes checked by hand in the simulator.

## Next steps

1. **Add Meta's SDK** as a Swift package (`https://github.com/meta/meta-wearables-dat-ios`) and write a `MetaGlassesAdapter` that conforms to `GlassesAdapter`, following Meta's CameraAccess sample. No screen code should need to change.
2. **Add the MWDAT keys** from `docs/ios_dat_setup.md` through local configuration only. Never commit the app ID or client token.
3. **Test with Meta's Mock Device Kit**, then on the real Ray-Ban Meta Gen 2 after it arrives (about December 22).
4. Build the Purchases and Review workflows; the Count and Deliveries tabs now provide the local inventory and vendor planning foundations.
5. **Running on a real iPhone** needs an Apple Developer team selected under Signing & Capabilities.

## Inventory boundary

Inventory starts empty on a new install and is stored locally on the iPhone. Existing JSON inventory snapshots are retained and loaded through the versioned/legacy-compatible store. Significant adjustments can be held for manager approval; decisions and movements are audited. Square integration remains preview-only, with no OAuth, live catalog sync, or stock write-back.

## Not done or not verified

- Meta Wearables SDK not added. No real device connection exists.
- Not run on a physical iPhone. No Apple Developer team is set.
- No app icon, recording, photo capture, audio, upload, or AI analysis (all out of scope for the first-screen milestone).
- Bundle ID `com.collectivemind.vision` is the suggestion from `docs/ios_dat_setup.md` and is not registered.
