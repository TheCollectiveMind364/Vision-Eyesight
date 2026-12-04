# Collective Vision — Android source scaffold

**Status:** Native Android app foundation now includes a Meta Wearables DAT 1.1.0 integration path for registration, device sessions, camera permission, and decoded camera preview. CI build/test verification and real-device validation are pending.

## Target and first milestone

- Initial hardware: Ray-Ban Meta Gen 2.
- Phone bridge: Android.
- First acceptance milestone: connect glasses and show the live camera preview in the Android app.
- Official integration source: Meta's CameraAccess sample, pinned for review to commit `73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4`.

## Meta Glasses Live Preview – Android App Concept

This diagram documents the intended first-milestone data path. It is an architecture concept, not evidence that the integration has been implemented or tested.

```mermaid
flowchart LR
    A["Ray-Ban Meta Gen 2"] -->|"Authorized camera stream via Meta DAT"| B["Collective Vision Android app"]
    B --> C["Live preview UI"]
    B --> D["Privacy and session controls"]
    D -->|"User can stop session"| B
    B -. "Later phase; not part of preview milestone" .-> E["Authenticated Collective API gateway"]
    E -.-> F["Approved AI services"]
```

**First-milestone boundary:** establish the authorized glasses-to-Android connection and render the live camera preview. Do not imply cloud upload, AI analysis, recording, or production deployment until each is separately implemented, permissioned, and verified. The Android app must make camera/session state visible and provide a clear stop control.

**Integration constraint:** use Meta's Wearables Device Access Toolkit (DAT) as the supported access path. Do not assume the glasses expose a direct camera stream to arbitrary third-party apps.

## First-screen interaction

The owner approved the initial app identity and button labels:

- App display name: **Collective Vision**
- Product identity: **Powered by The Hive**
- Primary connection action: **Open Eyes**
- Preview action: **Start Vision**
- Pause action: **Pause Vision**
- Session shutdown/disconnect action: **Close Eyes**

These labels are documented in [the first-screen UI specification](FIRST_SCREEN_UI_SPEC.md). The specification defines state-aware behavior and privacy requirements; it is not an implemented UI.

## Android foundation added on the feature branch

The Hive Pulse Compose screen includes device and camera status, Open Eyes, Start Vision, Pause Vision, Close Eyes, and an always-visible STOP VISION control. It does not simulate a connection or preview. The STOP control is enabled only when preview-active state is confirmed. No camera or microphone permission is declared in the foundation manifest.

## Meta Wearables integration

The Android app now calls the official Meta Wearables Device Access Toolkit APIs:

- Initializes the SDK after the Android Bluetooth Connect permission is granted.
- Uses **Open Eyes** to launch the Meta AI app authorization flow.
- Uses `AutoDeviceSelector` and `Wearables.createSession` to start a real device session.
- Checks and requests the glasses' DAT camera permission before attaching the camera capability.
- Starts a low-resolution, 15 FPS camera stream and renders SDK-decoded YUV frames in the app.
- **Pause Vision** and **STOP VISION** stop the camera capability while retaining the device session; **Close Eyes** ends the session and unregisters the app.
- No photo capture, recording, phone microphone, cloud upload, or AI processing is implemented.

The SDK's decoded frame buffer is currently treated as planar YUV 4:2:0 for conversion to the preview bitmap. Confirm color/layout and performance on a supported glasses device or Meta MockDevice before treating preview rendering as accepted.

## Developer credentials

For a registered app outside Meta Developer Mode, create a local-only `local.properties` file in `apps/collective-vision-android/`:

```properties
mwdat_application_id=YOUR_APPLICATION_ID
mwdat_client_token=YOUR_CLIENT_TOKEN
```

Do not commit these values. The app reads them into the Android manifest at build time. For development, enable Developer Mode in the Meta AI app and complete Meta's supported registration flow. The Android app's minimum supported version is API 31, matching Meta's CameraAccess sample.

## Official source to integrate

- Sample overview and setup: https://github.com/meta/meta-wearables-dat-android/tree/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess
- Main activity: https://github.com/meta/meta-wearables-dat-android/blob/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess/app/src/main/java/com/meta/wearable/dat/externalsampleapps/cameraaccess/MainActivity.kt
- Camera lifecycle implementation: https://github.com/meta/meta-wearables-dat-android/blob/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess/app/src/main/java/com/meta/wearable/dat/externalsampleapps/cameraaccess/camera/CameraViewModel.kt
- Wearables registration/device management: https://github.com/meta/meta-wearables-dat-android/blob/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess/app/src/main/java/com/meta/wearable/dat/externalsampleapps/cameraaccess/wearables/WearablesViewModel.kt

Meta's sample is the authoritative implementation reference for DAT calls. The Kotlin file in this directory is original Collective session-state foundation code; it does not pretend to implement Meta's SDK or camera streaming.

## Developer setup

1. An authorized person registers the application in the Meta Wearables Developer Center: https://developers.meta.com/wearables/
2. Review the DAT guide: https://developers.meta.com/wearables/device-access-toolkit/
3. Follow the current official sample prerequisites and build instructions.
4. Store `mwdat_application_id` and `mwdat_client_token` only in local developer configuration (for example, ignored `local.properties`) or approved secret storage. Never commit credentials.
5. Enable Developer Mode in the Meta AI app and follow Meta's supported registration/pairing flow.

## Planned source layout

- `app/src/main/java/com/collective/vision/session/` — provider-neutral session state and transitions.
- `app/src/main/java/com/collective/vision/device/meta/` — Meta DAT adapter, to be implemented from the pinned official sample.
- `app/src/main/java/com/collective/vision/camera/` — preview and capture UI.
- `app/src/main/java/com/collective/vision/privacy/` — consent, visible camera/transmission state, and stop controls.
- `app/src/main/java/com/collective/vision/network/` — later authenticated API gateway client.
- `app/src/test/` — state-transition tests.

## Not yet implemented or verified

- Gradle project and app-module configuration are now present on the feature branch; no build has yet been verified.
- Meta DAT integration is present but still requires CI build/test verification.
- No APK has yet been installed or run on a phone.
- No app-specific Developer Center credentials have been provided or configured.
- No physical glasses have been paired or tested from Collective Vision.
- Live preview rendering still requires device/mock validation; no upload or AI request is implemented.

See [the full MVP specification](../../docs/collective_vision_android_mvp.md), [the hardware handoff note](../../docs/collective_vision_hardware_handoff.md), and [the phone-side APK work plan](PHONE_SIDE_APK_WORK_PLAN.md).