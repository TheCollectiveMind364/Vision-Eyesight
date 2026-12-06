# Collective Vision — iOS app

**Status:** Runs in the iOS Simulator with simulated glasses. Meta's SDK is not added yet, and no physical glasses have been connected.
**Added by:** Claude (Claude Code), December 1, 2026, branch `ai/claude/ios-collective-vision`
**Platform decision:** iOS first, per `docs/ios_dat_setup.md` (Robert has the glasses and an iPhone). The Android track in `apps/collective-vision-android/` stays active.

## Unified Collective Vision role and parity

The iPhone running this app is designated the **Primary Node / Admin Client** for Collective Vision. The Android app is the **Secondary Node**. Both apps belong to the same product and repository; shared features and protocol changes must be implemented or tracked on both platforms.

The iPhone is the primary operator/admin interface for enrollment approval, policy/configuration, and node monitoring. Render remains the always-on backend gateway: an iOS app may be suspended in the background and must not be treated as an always-on server host. Admin authority is assigned and verified by the trusted backend; it must never be granted solely because a client labels itself "admin".

Every shared capability must have equivalent iOS and Android behavior, permission boundaries, error/recovery states, and tests. See `docs/COLLECTIVE_VISION_PRIMARY_IPHONE_AND_PLATFORM_PARITY.md` for the role model, security rules, and implementation sequence.

**Current status remains unchanged:** this role is the approved target architecture, not a claim that this simulator prototype is already enrolled as an admin node. The current mock glasses adapter and existing iOS limitations below still apply.

## What works today

- The approved first screen from `apps/collective-vision-android/FIRST_SCREEN_UI_SPEC.md`: **Collective Vision**, *Powered by The Hive*, with **Open Eyes**, **Start Vision**, **Pause Vision** and **Close Eyes**.
- Buttons enable only when their step is allowed. The screen changes only after the device side confirms each step.
- Camera status is always shown in words plus a LIVE badge, not by color alone. Pause stops frames; it doesn't just hide them.
- Close Eyes tears down in order (stop preview → end session → disconnect). If teardown fails it shows an error, never a false "Disconnected", and a retry resumes where it stopped.
- App layout with four tabs that follow the first experiment in `docs/collective_food_operations_assistant.md`: **Vision** (built), **Count**, **Purchases** and **Review** (labeled "Not built yet").

## How it's organized

| Path | What it is |
|---|---|
| `CollectiveVision/Session/VisionSessionState.swift` | Session states and reducer. Same rules as the Android Kotlin reducer. |
| `CollectiveVision/Device/GlassesAdapter.swift` | The one boundary between the app and any glasses. |
| `CollectiveVision/Device/MockGlassesAdapter.swift` | Simulated glasses with a moving test pattern labeled "SIMULATED GLASSES". |
| `CollectiveVision/Vision/` | First screen and its view model. |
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
4. **Build the Purchases tab** (receipt upload → purchase ledger), the first step of the two-week experiment.
5. **Running on a real iPhone** needs an Apple Developer team selected under Signing & Capabilities.

## Not done or not verified

- Meta Wearables SDK not added. No real device connection exists.
- Not run on a physical iPhone. No Apple Developer team is set.
- No app icon, recording, photo capture, audio, upload, or AI analysis (all out of scope for the first-screen milestone).
- Bundle ID `com.collectivemind.vision` is the suggestion from `docs/ios_dat_setup.md` and is not registered.
