# Collective Vision iOS — real glasses bring-up, December 11, 2026

**Recorded by:** Claude (Claude Code) at Robbie's request, branch `ai/claude/ios-combined`
**Scope:** iPhone app build and install, Meta glasses setup, and the first real-camera adapter. Business and governance matters are out of scope.

This record adds to earlier notes; it does not replace them. Where it differs from `docs/GLASSES_STATUS_2026-12-11.md` (branch `ai/grok/glasses-expected-today`), this record reflects what Robbie reported later the same day.

## Verified (observed by Claude or reported directly by Robbie in the session)

### Hardware and Meta setup (reported by Robbie)
- The Ray-Ban Meta Gen 2 glasses are in hand. They were paired through the **Meta AI** app on Robbie's iPhone. Robbie says the Android phone has also been repaired, which supersedes the "phone in repair" note on the Grok branch.
- **Developer Mode is on** in the Meta AI app.
  - Meta has required a verified developer organization since **December 9, 2026**. The personal Meta account signed in to Meta AI must be designated as that organization's test account. See https://wearables.developer.meta.com/docs/develop/verification/
  - A mismatch between two of Robbie's Meta accounts blocked this at first. The fix was to sign in to the Wearables Developer Center and the Meta AI app with the same account.
- Collective Vision **registered with Meta** through Meta AI: the card showed "Registered with Meta".
- The SDK at first reported the glasses as **needing an update** (`Compatibility.deviceUpdateRequired`). Robbie updated them through Meta AI and reported the update complete.
- **Not yet confirmed:** a live camera frame from the real glasses inside Collective Vision. The first test is pending.

### iPhone app (observed by Claude)
- `origin/main` was merged into `ai/claude/ios-combined` twice:
  - December 6: Hive admin, app icon, TestFlight pipeline.
  - December 11: Meta DAT 1.1.0 registration, Supabase business sign-in, honeycomb icon, Android inventory-sync rename.
- The live count and the camera-indicator fixes, which are not on main, were kept. Tabs: Vision, Hive, Count (live count), Inventory, Deliveries, then Purchases and Review under More.
- **New:** `CollectiveVision/Device/MetaGlassesAdapter.swift`, the first real camera adapter, built on `MWDATCore` and `MWDATCamera`. What it does:
  - **Connect:** checks registration and discovered devices, checks camera permission, and asks for it through Meta AI if needed.
  - **Start session:** opens a `DeviceSession` with `AutoDeviceSelector` and waits for `.started`.
  - **Start preview:** `addCamera` with raw video, low resolution, 15 fps. Listens to `videoFramePublisher`, turns frames into `UIImage`, and waits for `.streaming`.
  - **Stop preview / end session:** stops the stream and the camera and cancels the listeners. Then it stops the session.
  - **Timing:** each step waits up to 20 seconds for the device to confirm. Failures show a plain-language reason.
- **Vision tab additions:**
  - A **Simulated / Meta glasses** switch. It can only be changed while disconnected, so a live camera can't be orphaned.
  - Per-device status from the SDK: link state, compatibility, worn or not, arms open or folded, battery.
  - Buttons that open Meta AI to update the glasses firmware or the developer app on the glasses.
- **Tests:** 63 pass in the iPhone 17 simulator (Xcode 27.2, iOS 27.2), including 4 new tests for switching camera source safely.
- **Install:** installed and launched on Robbie's iPhone with `xcrun devicectl`. After the app was deleted and reinstalled, the phone needed the developer trusted again under Settings → General → VPN & Device Management. Developer Mode under Privacy & Security was already on.

## Assumptions
- The SDK treats a pair as "active" only when it is connected, compatible and probably worn. That's why the card said "Waiting for an active pair of glasses" until the update.
- Raw low-resolution streaming at 15 fps works over the default transport without the Wi-Fi entitlements. **This is not verified.**

## Known limits and workarounds (local to Robbie's install, not committed)
- **Personal Apple team:** Robbie's free personal team cannot sign the Access Wi-Fi Information and Hotspot entitlements in `CollectiveVision.entitlements`.
  - For the phone install, the app was built with an empty entitlements file passed as `CODE_SIGN_ENTITLEMENTS`. The repo's entitlements file is unchanged.
  - If streaming needs Wi-Fi transport, it will take a paid Apple Developer Program team.
- **7-day expiry:** apps signed by a personal team expire after 7 days. The current install expires around **December 18, 2026**.
- **Supabase:** the iPhone build has no `SUPABASE_ANON_KEY`, so business sign-in is unavailable and the app is used through **Continue in offline mode**.
- **Meta credentials:** `META_APP_ID` and `CLIENT_TOKEN` are not set. Meta's docs say these are required only outside Developer Mode, and none are committed.
- **Item detection production path is `RealInventoryDetector`.** It samples live frames, runs on-device OCR and barcode recognition, and matches against the local inventory catalog. `MockItemDetector` remains only for tests and previews.

## Unresolved / next steps
1. Robbie runs the first real-glasses test: Meta glasses → Open Eyes → Start Vision. Then record the result here or in the status register.
2. If the stream fails, capture the exact on-screen reason. Then decide between:
   - a paid Apple Developer team, to get the Wi-Fi entitlements, or
   - updating to DAT SDK 1.1.1, released December 8, 2026, which only fixes a 500 kbps bitrate cap.
3. Production detector is `RealInventoryDetector` (on-device OCR + barcode). Cloud vision services remain an open owner decision and are not used in the current path.
4. Open a pull request from `ai/claude/ios-combined` to `main` for human review. The live count, the camera-indicator fixes and the real adapter are not on main yet.

## Addendum: first live video from the real glasses (later on December 11, 2026)

This addendum updates the "Not yet confirmed" item above. The original wording is kept for the record.

**Verified (Robbie, on his iPhone):** live video from the Ray-Ban Meta Gen 2 glasses streams into Collective Vision's Vision tab through `MetaGlassesAdapter`.

How it got there:
1. **"No eligible device available."** `createSession` failed straight after Open Eyes. Fix: the adapter now waits up to 10 seconds for `AutoDeviceSelector` to pick an eligible pair. If none appears, it explains why from the SDK's per-device report: not connected, needs update, arms folded, or not worn.
2. **"The glasses didn't confirm the camera stream in time."** The session started but the stream never reached `.streaming`. Root cause: the app's `Info.plist` was missing two entries that `MWDATCore` validates.
   - `UIBackgroundModes` must contain `external-accessory`.
   - `UISupportedExternalAccessoryProtocols` must contain `com.meta.ar.wearable`.
   - Without them the SDK can't open its Bluetooth Classic link. The camera stream needs a "medium (BTC) or high (WiFi) bandwidth link" (SDK message), and Robbie's personal-team build has no Wi-Fi entitlements.
   - After both entries were added, the stream started over Bluetooth, **without** the Wi-Fi Information or Hotspot entitlements.
   - Both requirements come from strings in the SDK binary. They are not documented in the package README.
3. **Full screen:** tap the preview, or the expand button, to watch the feed full screen. Double-tap switches between the whole frame and fill. The view closes on its own when the camera stops, and the LIVE badge stays visible.
4. **Timeout errors** now include the last stream state and error the glasses reported.

**Still open:**
- Quality or bitrate over Bluetooth compared with Wi-Fi hasn't been measured.
- Item detection production path uses `RealInventoryDetector` (on-device).
- The personal-team install still expires around December 18, 2026.
