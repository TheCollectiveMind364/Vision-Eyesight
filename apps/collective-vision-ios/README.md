# Collective Vision — iOS app

**Status:** The SwiftUI app includes the live count (simulated detections) and camera-indicator fixes, local inventory, management approvals, barcode scanning, POS preview models, vendor delivery planning, Hive node controls, business sign-in, and the initial Meta DAT 1.1.0 registration/discovery integration. Live DAT camera sessions and frame streaming remain gated until the native adapter and device acceptance tests pass. Runs on Robbie's iPhone and in the simulator.
**Added by:** Claude (Claude Code), December 1, 2026, branch `ai/claude/ios-collective-vision`
**Platform decision:** iOS first, per `docs/ios_dat_setup.md` (Robert has the glasses and an iPhone). The Android track in `apps/collective-vision-android/` stays active.

## Meta glasses integration status

The iOS app now links the official Meta Wearables DAT 1.1.0 Swift package, exposes fail-closed runtime capabilities, and supports user-triggered registration plus device discovery/active-device readiness. **Update December 11, 2026:** `CollectiveVision/Device/MetaGlassesAdapter.swift` adds the first native `DeviceSession` and camera stream (raw, low resolution, 15 fps). The Vision tab has a **Simulated / Meta glasses** switch, which can only change while disconnected, and shows per-device link, compatibility, wear, hinge, and battery status from the SDK. The real glasses are paired, in Developer Mode, registered, and updated, and live video from them was **confirmed later that day** after the accessory keys were added to `Info.plist` (see the addendum in the bring-up record). See `docs/collective_vision_ios_real_glasses_bringup_2026-12-11.md`. See the [supported-model matrix](../../docs/collective_vision_meta_wearables_support_matrix.md), [adapter contract](../../docs/collective_vision_meta_wearables_cross_platform_contract.md), and [real-device readiness plan](../../docs/collective_vision_meta_wearables_real_device_readiness.md).

## Unified Collective Vision role and parity

Robbie's iPhone app is designated the **Primary Node / Admin Client**. The Android app is the **Secondary Node**. Both applications belong to one Collective Vision system and repository; shared capabilities, protocol changes, security behavior, and tests must be delivered or explicitly tracked on both platforms.

The iPhone is the primary operator interface for enrollment approval, policy/configuration, and node monitoring. Render remains the always-on backend gateway: an iOS app may be suspended in the background and must not be treated as an always-on server host. Admin authority is assigned and verified by the trusted backend, never by trusting a client-supplied role label.

See `docs/COLLECTIVE_VISION_PRIMARY_IPHONE_AND_PLATFORM_PARITY.md` for the role model, security rules, integration sequence, and completion criteria.

**Current status:** This is the approved target architecture. The iPhone is not yet enrolled as an admin node, and physical two-device Hive communication has not yet been verified.

## What works today

- The approved first screen from `apps/collective-vision-android/FIRST_SCREEN_UI_SPEC.md`: **Collective Vision**, *Powered by The Hive*, with **Open Eyes**, **Start Vision**, **Pause Vision** and **Close Eyes**.
- Buttons enable only when their step is allowed. The screen changes only after the device side confirms each step.
- Camera status is always shown in words plus a LIVE badge, not by color alone. Pause stops frames; it doesn't just hide them.
- When the camera is on and you switch tabs, a red bar at the top says so and links back to Vision.
- Close Eyes tears down in order (stop preview → end session → disconnect). If teardown fails it shows an error, never a false "Disconnected" or "camera off". If stopping the preview fails, it says the camera may still be on. A retry resumes where it stopped.
- **Live count (Count tab):** pick a storage area from the Utah location register, turn on the camera, and watch the inventory list build itself as items are spotted. Each item shows a count or range, a confidence level, and how it was seen (visually counted, label recognized, partially obscured). A second, clearer look refines an item in place. Hidden stock goes under "Couldn't see" as unknown, never guessed. The count pauses by itself if the camera stops, from any tab. Finishing shows a summary labeled as a preliminary estimate, not an official count, and nothing is saved.
- **Detections are simulated.** `MockItemDetector` replays a scripted ice cream shop walkthrough and the screen labels it "Simulated detections." No real image analysis happens yet.
- **Inventory tab:** local inventory with search, add and edit, Set / Receive / Deduct with confirmation, barcode scanning, manager PIN approval for large changes, and an append-only movement history.
- **Deliveries tab:** local vendor delivery planner.
- Seven tabs: **Vision**, **Hive** (node admin), **Count** (live count), **Inventory**, **Deliveries**, then **Purchases** and **Review** (planned) under **More** on iPhone.

## How it's organized

| Path | What it is |
|---|---|
| `CollectiveVision/Session/VisionSessionState.swift` | Session states and reducer. Same rules as the Android Kotlin reducer. |
| `CollectiveVision/Device/GlassesAdapter.swift` | The one boundary between the app and any glasses. |
| `CollectiveVision/Device/MockGlassesAdapter.swift` | Simulated glasses with a moving test pattern labeled "SIMULATED GLASSES". |
| `CollectiveVision/Vision/` | First screen and its view model. |
| `CollectiveVision/Count/` | Live count: session logic, item models, the detector boundary (`ItemDetector`) and its simulated version, and the screen. |
| `CollectiveVision/Inventory/` | Local inventory, manager approvals, barcode scanner, POS preview, and vendor delivery planning. |
| `CollectiveVision/App/` | App entry, tab layout, camera bar, placeholder screens. |
| `CollectiveVisionTests/` | 63 tests covering the reducer, first-screen acceptance checks, live count, inventory, persistence, vendor models and the Hive node client. |

Files added inside these folders are picked up by Xcode automatically.

## Run it

Open `CollectiveVision.xcodeproj` in Xcode, choose an iPhone simulator, and press Run. Or from Terminal:

```bash
xcodebuild test -project CollectiveVision.xcodeproj -scheme CollectiveVision -destination 'platform=iOS Simulator,name=iPhone 17'
```

Verified December 1, 2026: Xcode 27.2, iOS 27.2 simulator (iPhone 17), all 47 tests passed (December 5, combined build); 54 tests passed December 6 after merging main (Hive admin, app icon, TestFlight pipeline); 59 tests passed December 11 after merging main (Meta DAT, business sign-in, honeycomb icon); 63 after adding the real glasses adapter and camera-source switching tests. Open Eyes → Start Vision → Close Eyes, the camera bar on other tabs, and a full live count of Freezer 1 checked by hand in the simulator.

## Next steps (glasses and live count)

1. **Real camera feed:** confirmed December 11, 2026. Next, measure stream quality and test with the Wi-Fi transport on a paid Apple team.
2. **Add the MWDAT keys** from `docs/ios_dat_setup.md` through local configuration only. Never commit the app ID or client token.
3. **Test with Meta's Mock Device Kit**, then on the real Ray-Ban Meta Gen 2 after it arrives (about December 22).
4. **Replace the simulated detector with real image analysis.** Write a detector that sends selected frames to an approved AI vision service through a Collective backend and returns the same `Detection` results. The AI provider is still an open owner decision (`docs/collective_vision_android_mvp.md`, section 6).
5. **Build the Purchases tab** (receipt upload → purchase ledger), the first step of the two-week experiment.
6. **Running on a real iPhone** needs an Apple Developer team selected under Signing & Capabilities.

## Inventory boundary

Inventory starts empty on a new install and is stored locally on the iPhone. Existing JSON inventory snapshots are retained and loaded through the versioned/legacy-compatible store. Significant adjustments can be held for manager approval; decisions and movements are audited. Square integration remains preview-only, with no OAuth, live catalog sync, or stock write-back.

## Next steps (Hive)

1. Add a thin authenticated Hive client adapter and backend-verified iPhone admin enrollment. Never trust a client-supplied role label.
2. Implement the same node identity, heartbeat, messaging, acknowledgement, reconnect, and revocation behavior in iOS and Android.
3. Add iOS admin screens for approving and monitoring nodes, with explicit confirmation and audit records.
4. Keep Meta Wearables SDK integration and physical-glasses validation as separate acceptance gates.
5. Build the Purchases and Review workflows to match Android behavior.

## Not done or not verified

- Meta DAT 1.1.0 is linked. Live video from the real Ray-Ban Meta Gen 2 was confirmed on Robbie's iPhone on December 11, 2026, over Bluetooth Classic. That needs the `external-accessory` background mode and the `com.meta.ar.wearable` accessory protocol in `CollectiveVision-Info.plist`. Bitrate and quality haven't been measured.
- Robbie's personal Apple team can't sign the Wi-Fi Information and Hotspot entitlements. His phone builds override `CODE_SIGN_ENTITLEMENTS` with an empty file, which isn't committed, and personal-team installs expire after 7 days.
- Runs on Robbie's iPhone. Signing uses Robbie's personal Apple team, passed at build time; the project file still has no team set.
- No real AI image analysis: Count's detections are scripted. No recording, photo capture, audio, or upload.
- Live count results are not saved anywhere.
- No live Hive node enrollment or physical two-device communication is claimed.
- Bundle ID `com.collectivemind.vision` is the suggestion from `docs/ios_dat_setup.md` and is not registered.


## Ember visual identity

The December 16, 2026 owner decision designates the saved full-body **Ember** reference as the single immutable Ember appearance across all Collective applications and websites. iOS must use the same original source as Android and the website. Do not redesign, regenerate, retouch, recolor, or substitute another character. Only proportional crops/resizing for UI layouts are allowed. The shared master is planned at `assets/brand/ember/ember-master.jpg`; it must be committed before iOS UI replacement is considered complete. The approved source is saved in the user's reference-image library under the name **Ember**. See [the canonical visual standard](../../assets/brand/EMBER_VISUAL_STANDARD.md).
