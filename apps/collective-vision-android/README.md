# Collective Vision — Android application foundation

**Status:** Native Android project and Hive Pulse first-screen foundation added. Build and test execution are not yet verified. Meta DAT integration and live preview are not implemented.

## App identity

- Display name: **Collective Vision**
- Product identity: **Powered by The Hive**
- Proposed application ID: com.collective.vision (verify availability and Meta registration requirements before release)
- Android project: Kotlin, Jetpack Compose, Material 3
- Initial hardware target: Ray-Ban Meta Gen 2 through Meta's supported Wearables Device Access Toolkit (DAT)

## What this branch adds

- Gradle Kotlin DSL project and app module configuration.
- Minimal launcher manifest with no camera, microphone, network, or storage permissions.
- Hive Pulse Compose screen with connection state, camera state, preview placeholder, Open Eyes, Start Vision, Pause Vision, Close Eyes, and a persistent Stop Vision control.
- Existing provider-neutral session reducer retained unchanged.
- Unit tests for the approved lifecycle, invalid transitions, and explicit failure state.

The screen intentionally does not simulate a successful connection or preview. Until a real adapter is integrated, Open Eyes reports that connection is unavailable and lifecycle controls remain disabled unless their required confirmed state exists. Stop Vision is always visible and becomes enabled only in a confirmed preview-active state.

## Build configuration notes

- Configured for Android Gradle Plugin 8.13.2, Kotlin 2.2.21, Java 17, and compile/target SDK 36.
- minSdk 26 is provisional, not a confirmed Meta DAT compatibility claim. Recheck SDK and toolchain versions against the pinned official Meta CameraAccess sample before DAT integration.
- The Gradle wrapper is not included; use a compatible installed Gradle toolchain or add the wrapper from a verified Android workstation.
- No APK build, installation, unit-test run, Meta authorization, glasses pairing, or live preview is claimed.

## Meta integration boundary

Use Meta's official sample as the source of truth for DAT APIs and lifecycle callbacks. Do not invent SDK calls or bypass Meta pairing/authorization. Add the adapter only after validating the current sample, SDK version, application registration requirements, and supported Android versions.

- Meta CameraAccess sample: https://github.com/meta/meta-wearables-dat-android/tree/73193a6faa0dcd651b12cd8ebb47b9e6dc14bfc4/samples/CameraAccess
- Meta Wearables Developer Center: https://developers.meta.com/wearables/
- Meta Wearables DAT guide: https://developers.meta.com/wearables/device-access-toolkit/

## Source layout

- app/src/main/java/com/collective/vision/MainActivity.kt — Compose first screen.
- app/src/main/java/com/collective/vision/session/VisionSessionState.kt — provider-neutral lifecycle reducer.
- app/src/test/java/com/collective/vision/session/VisionSessionStateTest.kt — reducer unit tests.
- app/src/main/AndroidManifest.xml — launcher app manifest.

## Security and privacy

- No credentials or signing material belong in the repository.
- No camera/microphone permission is declared until a feature requires it and its consent flow is implemented.
- No recording, audio, cloud upload, AI analysis, or background capture is included.
- A UI foundation is not evidence of DAT authorization, camera access, or device compatibility.

See FIRST_SCREEN_UI_SPEC.md, SESSION_STATE_TEST_MATRIX.md, and PHONE_SIDE_APK_WORK_PLAN.md.
