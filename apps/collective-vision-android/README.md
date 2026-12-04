# Collective Vision — Android app

**Status:** The Android app and Meta Wearables Device Access Toolkit (DAT) 1.1.0 integration are implemented on `feature/collective-vision-android-foundation`. Earlier integration commits passed CI. The latest recorded PR-head run was cancelled before checkout, so it provides no build/test result. MockDevice and physical-glasses validation remain outstanding.

## First milestone

Connect compatible Ray-Ban Meta glasses through Meta's supported DAT flow and show an explicitly started live camera preview on the Android phone.

- App name: **Collective Vision**
- Product identity: **Powered by The Hive**
- Android application ID: `com.collective.vision`
- Minimum Android version: API 31
- Compile/target SDK: API 36
- Java/Kotlin target: 17
- DAT SDK: 1.1.0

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

The preview uses the SDK's default decoded YUV frame path (`compressVideo` is not enabled). The converter currently assumes tightly packed planar I420 (Y, U, V), validates that the buffer length is exactly `width * height * 3 / 2`, and rejects other lengths rather than displaying a potentially corrupted frame. Meta's public Android guidance documents decoded YUV data but does not specify the plane layout or row/pixel strides. Confirm I420 layout, color, rotation, and performance against MockDevice and supported glasses before accepting live preview as complete.

## Privacy boundary

This milestone does not implement photo capture, video recording, microphone/audio, cloud upload, AI processing, or background capture. The preview is user-started and stopped when the app backgrounds. The manifest declares Android CAMERA permission to match Meta's official CameraAccess integration setup. The app does not invoke the phone camera or request phone-camera access at runtime; camera authorization for the glasses is handled through the DAT permission flow in Meta AI. RECORD_AUDIO is not declared or requested.

## Developer setup

1. Register the app through [Meta Wearables Developer Center](https://developers.meta.com/wearables/).
2. For local development, enable Developer Mode in the Meta AI app and follow Meta's supported authorization flow.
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

The GitHub Actions workflow currently installs Gradle 8.13 and runs:

```bash
gradle -p apps/collective-vision-android testDebugUnitTest assembleDebug
```

The CI job supplies empty `mwdat_application_id` and `mwdat_client_token` placeholders when no local `local.properties` exists. Such a debug APK is intended for Meta Developer Mode testing; registered-app credentials must be configured privately. A committed Gradle wrapper is still a follow-up task so local and CI builds can use the project's pinned Gradle distribution.

It uploads `collective-vision-debug-apk` only when the build and tests succeed. A successful CI build verifies compilation and the configured unit tests; it does not prove installation, Meta registration, glasses pairing, or a working camera preview.

See the PR #13 workflow run for the exact commit-specific result. The last recorded run was cancelled during checkout and produced no APK; wait for a successful run on the updated PR head. APKs from older commits must not be treated as the artifact for a newer PR head.

## Remaining acceptance work

- [ ] Current PR head completes CI build and unit tests.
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
