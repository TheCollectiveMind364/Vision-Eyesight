# Collective Vision — Android app

**December 16, 2026 · [Review whole label names on both phones](../InventoryBots/Academy/records/2026-12-16/label-review/README.md)** · [Paired build and test status](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177). Earlier previews below use the original picker.

**December 16, 2026 · [Current Counter preview](../InventoryBots/Academy/records/2026-12-16/practice-profiles/README.md)** · [Latest verified profile build](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49950052810). In offline practice choose a front label and verify its barcode to remember it across sessions. The option is disabled in a signed-in business. Keep your existing inventory app installed.

**December 16, 2026 · [Get Vision Counter Preview and compare iPhone](../InventoryBots/Academy/records/2026-12-16/android-counter/README.md)** · In the preview use **Inventory → Ask camera** for local live practice. It has a separate package ID. Keep the original app and its data. [Paired update checks](../InventoryBots/Evaluation/CameraParity/README.md).

**December 16, 2026 · [Live Ask camera update](../InventoryBots/Academy/records/2026-12-16/android-counter/README.md)** · The [original table](FACE_BLUR.md) records the December 14 baseline. Live Counter practice now opens the rear phone camera and displays the direct feed with permission. It does not automatically detect or blur faces. Keep people and private details out of view. The separate glasses and imported-photo paths retain their checks.

**Status:** The Android app and Meta Wearables Device Access Toolkit (DAT) 1.1.0 integration are implemented on `feature/collective-vision-android-foundation`. The committed Gradle 8.13 wrapper is used by CI. Workflow run #60 passed on exact PR head `61cd4fe07fd6e8ee60fce5792fecce9f6a2ff297` and uploaded the matching debug APK. The owner reports that this APK downloaded, installed, and is working on the Android phone. This is the current known-good phone-install baseline. MockDevice and physical-glasses validation remain outstanding.

**Current main verification (December 7, 2026):** The unified Android DAT implementation is present on `main`. GitHub Actions run [#47882716609](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/47882716609) passed unit tests, debug APK assembly, the API 36 Meta DAT MockDevice instrumentation test, and APK artifact upload. The older PR #13 branch was closed as superseded; its stale app foundation was not merged over current code. Physical-glasses testing remains outstanding.

## Meta glasses model coverage

The app is being prepared for the full current Meta DAT portfolio, not just Ray-Ban Meta Gen 2. Device support and each capability (camera, photo, speech/audio, display, inputs, and motion) must be discovered from the active DAT device/session. See the [supported-model matrix](../../docs/collective_vision_meta_wearables_support_matrix.md), [adapter contract](../../docs/collective_vision_meta_wearables_cross_platform_contract.md), and [real-device readiness plan](../../docs/collective_vision_meta_wearables_real_device_readiness.md). Current Android DAT camera/session integration is present; Mock Device Kit and physical model-family validation remain separate acceptance gates.

## First milestone

Connect compatible Ray-Ban Meta glasses through Meta's supported DAT flow and show an explicitly started live camera preview on the Android phone.

- App name: **Collective Vision**
- Product identity: **Powered by The Hive**
- Visual system: near-black graphite surfaces, low-contrast honeycomb geometry, amber-gold hexagonal Hive core, compact network telemetry, dedicated Vision Feed with explicit LIVE/STANDBY state, and high-contrast actions.
- Launcher icon and Android system bars use the matching Hive palette.
- **STOP VISION** remains fixed outside scrolling content and always visible.
- Android application ID: `com.collective.vision`
- Minimum Android version: API 31
- Compile/target SDK: API 36
- Java/Kotlin target: 17
- DAT SDK: 1.1.0
- Gradle: 8.13 (pinned in the committed wrapper)

The application ID is configured in Gradle; confirm it matches the app registration in Meta Wearables Developer Center before using registered-app credentials.

## Implemented app behavior

- Requests Android Bluetooth Connect permission, then initializes Meta DAT.
- **Open Eyes** starts Meta AI app authorization/registration.
- **Start Vision** creates an `AutoDeviceSelector` device session, waits for the session to reach `STARTED`, checks DAT camera permission, and requests permission through Meta AI when needed.
- Starts a low-resolution 15 FPS DAT camera stream and displays incoming decoded YUV frames.
- **Pause Vision** and the always-visible **STOP VISION** control stop the camera capability while retaining the session.
- **Close Eyes** ends the active device session while keeping app authorization intact; unregistration is intentionally not part of this session control.
- Stops the preview when the app moves to the background.
- Shows connection/session state separately from camera-preview state.

The preview uses the SDK's default decoded YUV frame path (`compressVideo` is not enabled). The converter currently assumes tightly packed planar I420 (Y, U, V), validates that the buffer length is exactly `width * height * 3 / 2`, and rejects other lengths rather than displaying a potentially corrupted frame. The converter reuses its frame-sized byte/pixel scratch arrays, and the preview reuses its Android Bitmap while publishing a lightweight Compose image wrapper per frame. Meta's public Android guidance documents decoded YUV data but does not specify the plane layout or row/pixel strides. I420 layout, color, rotation, and performance remain unverified until checked against MockDevice and supported glasses; do not treat scratch-buffer reuse as validation of the pixel format.

## Integrated inventory

The same app includes an **Open Inventory** entry point. Inventory uses a dedicated local Activity with product search/edit, barcode scanning, explicit Set on hand / Receive / Deduct operations, manager approval thresholds, approval history, stock movement audit, reversible movements, and vendor delivery planning. A new installation starts with an empty inventory; no example stock is seeded. Data remains local to the device in this milestone.

Square support is preview/planning only. Live OAuth, catalog synchronization, or stock write-back is not connected. See [inventory implementation status](INVENTORY_IMPLEMENTATION_STATUS.md), [manager approval contract](../../docs/manager-approval-auth-contract.md), and [Square backend contract](SQUARE_BACKEND_CONTRACT.md).

## Privacy boundary

This milestone does not implement glasses photo capture, phone-camera capture, video recording, microphone/audio, upload of frames, or background capture. The preview is user-started and stopped when the app backgrounds. The manifest declares Android CAMERA permission to match Meta's official CameraAccess integration setup. It also declares INTERNET because Meta's official CameraAccess sample lists it among the permissions required by the DAT SDK, and because sign-in and inventory sync use the network. This app does not upload preview frames. The app does not invoke the phone camera or request phone-camera access at runtime; camera authorization for the glasses is handled through the DAT permission flow in Meta AI. RECORD_AUDIO is not declared or requested.

**Face blur (2026-12-14).** Decoded glasses preview frames and chosen label photos go through one on-device gate before display or text recognition. Face blur is applied before display; detection can miss faces. Recall is not yet measured. A frame that fails the check is not shown and is not read. Point the camera at shelves and products, not people. The Play services barcode scanner still does not give this app a frame. There is no phone-camera source and no object-detector or feature-print path in this app. Bundled ML Kit face detection may send usage metrics, not images, to Google. Blocking that telemetry is an open owner decision. The drop rate on a moto g 2025 (XT2513V) has not been measured. Details and the limits are in [FACE_BLUR.md](FACE_BLUR.md). The older privacy sentences that said this milestone does not implement photo capture, and that the app adds no cloud processing, were rewritten because they were no longer accurate. The previous wording is in git history.

The manifest registers an app-specific `collectivevision://` callback scheme, matching the official CameraAccess sample's intent-filter pattern (the sample uses its own `cameraaccess://` scheme and does not add an app-level `onNewIntent` handler). This app likewise does not add an unverified callback handler; confirm the real registered-app authorization round trip on MockDevice and supported glasses before treating deep-link behavior as accepted.

## Developer setup

1. Register the app through [Meta Wearables Developer Center](https://developers.meta.com/wearables/).
2. For local development, enable Developer Mode in the Meta AI app. Meta's SDK requires both manifest placeholders to be the literal value `0` in Developer Mode; the Gradle defaults now do this automatically.
3. Create a local-only `local.properties` file in `apps/collective-vision-android/` when using registered-app credentials:

   ```properties
   mwdat_application_id=YOUR_APPLICATION_ID
   mwdat_client_token=YOUR_CLIENT_TOKEN
   ```

4. Never commit application credentials, client tokens, signing keys, or passwords.

The DAT Android SDK is published to Maven Central. The official SDK repository and current CameraAccess sample are the implementation references:

- [Meta Wearables DAT Android repository](https://github.com/meta/meta-wearables-dat-android)
- [Official CameraAccess sample](https://github.com/meta/meta-wearables-dat-android/tree/main/samples/CameraAccess)
- [DAT Android getting started](https://developers.meta.com/wearables/device-access-toolkit/)

## Build and verification

From `apps/collective-vision-android/`:

```bash
./gradlew testDebugUnitTest assembleDebug
```

The committed Gradle wrapper pins Gradle 8.13 and verifies the distribution checksum. GitHub Actions uses this same wrapper to run unit tests and assemble the debug APK, then uploads `collective-vision-debug-apk` only when the build and tests succeed.

When no local `local.properties` exists, the debug build uses Meta's documented Developer Mode values: `mwdat_application_id=0` and `mwdat_client_token=0`. This is intentional, not an empty credential configuration. For a registered app, override both values in the ignored local `local.properties` file with the credentials from Wearables Developer Center. A successful CI build verifies compilation and the configured unit tests; it does not prove Meta registration, glasses pairing, or a working camera preview.

Workflow run #60 passed on exact PR head `61cd4fe07fd6e8ee60fce5792fecce9f6a2ff297` and uploaded artifact `collective-vision-debug-apk` (artifact ID `15905367099`, SHA-256 `d89cfe2b0534789534f80bf160ced0722ed2e7e7142dd687b63aee881f87017e`). The owner reports successful download, installation, and operation of this APK on the Android phone.

## Acceptance status

- [x] Current PR head completes CI build and unit tests and uploads its APK (workflow #60).
- [x] Owner-reported phone installation and successful launch/operation of the current APK.
- [ ] Validate registration and session lifecycle with Meta MockDevice.
- [ ] Validate camera permission and preview with supported Ray-Ban Meta glasses.
- [ ] Confirm frame layout, color, orientation, and performance on target hardware.
- [ ] Verify STOP VISION and background shutdown behavior on device.
- [ ] Confirm the registered application ID and credentials with the authorized Meta app owner.

The phone installation result does not imply that Meta registration, MockDevice, or physical-glasses camera streaming has passed.

## Related project documents

- [First-screen UI specification](FIRST_SCREEN_UI_SPEC.md)
- [Phone-side APK work plan](PHONE_SIDE_APK_WORK_PLAN.md)
- [Session-state test matrix](SESSION_STATE_TEST_MATRIX.md)
- [Android MVP specification](../../docs/collective_vision_android_mvp.md)
- [Hardware handoff](../../docs/collective_vision_hardware_handoff.md)
