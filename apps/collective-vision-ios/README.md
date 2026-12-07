# Collective Vision — iOS app

**Status:** The existing SwiftUI app includes local inventory, management approvals, barcode scanning, POS preview models, and vendor delivery planning. The glasses boundary now has a tested runtime-capability contract, and the official Meta DAT 1.1.0 Swift package is linked to the iOS app target. App launch initializes DAT and forwards Meta AI registration callbacks; the Vision screen still uses `MockGlassesAdapter`, so live device discovery, session control, and camera preview are not implemented yet. The corrected package/configuration build and test workflow passed on the macOS 26 / Xcode 26 toolchain. No physical glasses have been connected.
**Added by:** Claude (Claude Code), December 1, 2026, branch `ai/claude/ios-collective-vision`
**Platform decision:** iOS first, per `docs/ios_dat_setup.md` (Robert has the glasses and an iPhone). The Android track in `apps/collective-vision-android/` stays active.

## Unified Collective Vision role and parity

Robbie's iPhone app is designated the **Primary Node / Admin Client**. The Android app is the **Secondary Node**. Both applications belong to one Collective Vision system and repository; shared capabilities, protocol changes, security behavior, and tests must be delivered or explicitly tracked on both platforms.

The iPhone is the primary operator interface for enrollment approval, policy/configuration, and node monitoring. Render remains the always-on backend gateway: an iOS app may be suspended in the background and must not be treated as an always-on server host. Admin authority is assigned and verified by the trusted backend, never by trusting a client-supplied role label.

See `docs/COLLECTIVE_VISION_PRIMARY_IPHONE_AND_PLATFORM_PARITY.md` for the role model, security rules, integration sequence, and completion criteria.

**Current status:** This is the approved target architecture. The iPhone is not yet enrolled as an admin node, and physical two-device Hive communication has not yet been verified.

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
| `CollectiveVisionTests/` | Reducer, inventory, persistence, and model tests. |

Files added inside these folders are picked up by Xcode automatically.

## Run it

Open `CollectiveVision.xcodeproj` in Xcode, choose an iPhone simulator, and press Run. Or from Terminal:

```bash
xcodebuild test -project CollectiveVision.xcodeproj -scheme CollectiveVision -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Inventory boundary

Inventory starts empty on a new install and is stored locally on the iPhone. Existing JSON inventory snapshots are retained and loaded through the versioned/legacy-compatible store. Significant adjustments can be held for manager approval; decisions and movements are audited. Square integration remains preview-only, with no OAuth, live catalog sync, or stock write-back.

## Next steps

1. Add a thin authenticated Hive client adapter and backend-verified iPhone admin enrollment. Never trust a client-supplied role label.
2. Implement the same node identity, heartbeat, messaging, acknowledgement, reconnect, and revocation behavior in iOS and Android.
3. Add iOS admin screens for approving and monitoring nodes, with explicit confirmation and audit records.
4. Finish the native Meta DAT adapter and Vision-screen registration/session/stream integration described in [iOS DAT implementation notes](../../docs/collective_vision_meta_dat_ios_implementation.md), then keep MockDevice and physical-glasses validation as separate acceptance gates.
5. Build the Purchases and Review workflows to match Android behavior.

## Not done or not verified

- Live Meta DAT device discovery, registration UI, session creation, and camera-frame rendering are not connected to the Vision screen. No real device connection exists.
- Not run on a physical iPhone. No Apple Developer team is set.
- No live Hive node enrollment or physical two-device communication is claimed.
- Bundle ID `com.collectivemind.vision` is the suggestion from `docs/ios_dat_setup.md` and is not registered.
