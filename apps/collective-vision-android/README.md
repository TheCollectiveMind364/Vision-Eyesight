# Collective Vision — Android app

**Status:** The Android app and Meta Wearables Device Access Toolkit (DAT) 1.1.0 integration are implemented on `feature/collective-vision-android-foundation`. The committed Gradle 8.13 wrapper is used by CI. Workflow run #44 passed on commit `bb0946d25ec9ca1bef7b6598b4706cc26e8b61de` and uploaded a debug APK. Later camera lifecycle changes require their own successful CI run before their APK is used. MockDevice and physical-glasses validation remain outstanding.

## First milestone

Connect compatible Ray-Ban Meta glasses through Meta's supported DAT flow and show an explicitly started live camera preview on the Android phone.

- App name: **Collective Vision**
- Product identity: **Powered by The Hive**
- Visual system: dark graphite surfaces, amber-gold honeycomb geometry, Hive network telemetry, hexagonal launcher icon, and a dedicated always-visible STOP VISION control.
- Android system bars and app launch appearance use the matching dark Hive palette.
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

## Privacy boundary

This milestone does not implement photo capture, video recording, microphone/audio, cloud upload, AI processing, or background capture. The preview is user-started and stopped when the app backgrounds. The manifest declares Android CAMERA permission to match Meta's official CameraAccess integration setup. It also declares INTERNET because Meta's official CameraAccess sample lists it among the permissions required by the DAT SDK; this app itself does not upload preview frames or add cloud processing. The app does not invoke the phone camera or request phone-camera access at runtime; camera authorization for the glasses is handled through the DAT permission flow in Meta AI. RECORD_AUDIO is not declared or requested.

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

When no local `local.properties` exists, the debug build uses Meta's documented Developer Mode values: `mwdat_application_id=0` and `mwdat_client_token=0`. This is intentional, not an empty credential configuration. For a registered app, override both values in the ignored local `local.properties` file with the credentials from Wearables Developer Center. A successful CI build verifies compilation and the configured unit tests; it does not prove installation, Meta registration, glasses pairing, or a working camera preview.

Workflow run #44 passed on commit `bb0946d25ec9ca1bef7b6598b4706cc26e8b61de` and uploaded the corresponding debug APK. Later commits must pass their own workflow before their APK is used for device testing.

## Remaining acceptance work

- [x] Current wrapper-based PR head completes CI build and unit tests and uploads its APK.
- [ ] Install the current-head debug APK on a supported Android phone.
- [ ] Validate registration and session lifecycle with Meta MockDevice.
- [ ] Validate camera permission and preview with supported Ray-Ban Meta glasses.
- [ ] Confirm frame layout, color, orientation, and performance on target hardware.
- [ ] Verify STOP VISION and background shutdown behavior on device.
- [ ] Confirm the registered application ID and credentials with the authorized Meta app owner.

No physical-glasses or MockDevice success is claimed until those tests are actually performed.

## Related project documents

- [First-screen UI specification](FIRST_SCREEN_UI_SPEC.md)
- [Phone-side APK work plan](PHONE_SIDE_APK_WORK_PLAN.md)
- [Session-state test matrix](SESSION_STATE_TEST_MATRIX.md)
- [Android MVP specification](../../docs/collective_vision_android_mvp.md)
- [Hardware handoff](../../docs/collective_vision_hardware_handoff.md)
