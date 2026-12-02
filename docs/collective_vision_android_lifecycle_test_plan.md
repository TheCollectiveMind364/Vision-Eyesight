# Collective Vision — Android Lifecycle and Acceptance Test Plan

**Status:** Test plan defined; execution blocked until a supported Android development workstation and project build are available.  
**Target:** Ray-Ban Meta Gen 2 → Android phone → live camera preview.  
**Implementation reference:** Meta's official Wearables DAT CameraAccess sample.  
**Governance:** James Robert Berry and Robbie hold equal co-final authority over internal project scope, repository decisions, and approvals. Company spending, legal commitments, and signatory authority remain subject to separate company authorization and applicable law.

## 1. Purpose and test boundary

This plan turns the first Android milestone into observable pass/fail checks. It does not claim that the app, Meta DAT integration, emulator flow, or physical-glasses connection has been built or tested.

The first milestone is complete only when a supported physical glasses device can establish an authorized DAT session and deliver a live camera preview to the Android app, with reliable stop/disconnect behavior.

MockDeviceKit results are useful for development but must be reported separately from physical-device results.

## 2. Required test environment record

For every test run, record:

- Test run ID and date/time (include timezone)
- Git commit SHA and app build variant
- Android phone make/model, Android version, and security patch
- Android Studio, JDK, Gradle, Android Gradle Plugin, Kotlin, compile SDK, and minimum SDK versions
- Meta AI app version and glasses firmware version
- Glasses model and region/account eligibility
- Meta DAT SDK version
- MockDeviceKit version/configuration, if used
- Network conditions (Wi-Fi, cellular, offline, Bluetooth state)
- Test operator and whether the test used simulated or physical hardware
- Expected result, actual result, pass/fail/blocked, logs/evidence reference, and issue link

Do not include client tokens, passwords, private keys, personal account data, or unredacted sensitive video in test logs.

## 3. State-machine tests for the current Kotlin reducer

Source under test: `apps/collective-vision-android/app/src/main/java/com/collective/vision/session/VisionSessionState.kt`.

The reducer must be pure and deterministic. Add unit tests for:

| ID | Starting state | Event | Expected result |
|---|---|---|---|
| SM-01 | Disconnected | DeviceConnected | Connected |
| SM-02 | Connected | SessionStarted | SessionActive |
| SM-03 | SessionActive | PreviewStarted | PreviewActive |
| SM-04 | PreviewActive | PreviewStopped | SessionActive |
| SM-05 | SessionActive | SessionEnded | Connected |
| SM-06 | Connected | DeviceDisconnected | Disconnected |
| SM-07 | Disconnected | SessionStarted | State unchanged |
| SM-08 | Connected | PreviewStarted | State unchanged |
| SM-09 | PreviewActive | SessionEnded | State unchanged until preview is stopped, unless adapter safely performs ordered teardown |
| SM-10 | Any active state | OperationFailed | Failed with a safe, user-readable message |
| SM-11 | Failed | Recovery/reconnect action | Explicitly defined recovery state; no implicit success |
| SM-12 | Any connected/session/preview state | Unexpected device disconnect | Safe teardown and Disconnected or Failed state, with resources released |

**Review finding:** the current reducer accepts `DeviceDisconnected` only from `Connected`. It does not define explicit recovery from `Failed`. Before DAT integration, the implementation should define how an unexpected disconnect tears down an active preview/session and how a user-initiated retry returns from failure. Do not silently treat a failed operation as a successful disconnect.

## 4. App and permission tests

- PERM-01: First launch explains why camera/device permissions are required before requesting them.
- PERM-02: User denies a required permission; app remains usable in a safe disconnected state and explains the limitation.
- PERM-03: User later grants permission in Android settings; app can retry without reinstalling.
- PERM-04: Permission is revoked while app is running; camera/session stops safely and UI reflects the change.
- PERM-05: Only permissions required by the current DAT sample and implemented features are requested. Do not inherit microphone, audio, background-service, or unrelated permissions without a documented need.
- PERM-06: No camera capture or transmission begins merely because the app launches or a device pairs.

## 5. Device and session tests

- DEV-01: No glasses paired; app displays Disconnected and a clear next action.
- DEV-02: Supported glasses available; user initiates connection and app reports the actual connection result.
- DEV-03: Unsupported/unavailable device; app reports a recoverable error without crashing.
- DEV-04: User cancels pairing/authorization; app does not loop or repeatedly prompt.
- SES-01: Session starts only after a valid device connection and required authorization.
- SES-02: Duplicate start-session action does not create duplicate sessions.
- SES-03: User ends the session; session resources are released.
- SES-04: Glasses power off, disconnect, or leave supported range during a session; app stops preview and reports loss of connection.
- SES-05: Reconnect after interruption requires a confirmed new connection/session; no stale session is presented as active.

## 6. Camera preview tests

- CAM-01: Preview starts only after an active authorized session.
- CAM-02: Valid frames render with correct orientation/aspect handling and no persistent frozen frame.
- CAM-03: No frames arrive; app shows a clear waiting/error state rather than claiming preview is live.
- CAM-04: User stops preview; frame processing ends promptly.
- CAM-05: User ends session while preview is active; app performs safe ordered teardown (stop preview, release camera resources, end session).
- CAM-06: Rapid start/stop taps do not create duplicate streams or crash.
- CAM-07: Camera/device state changes are reflected in the UI; a stale frame is not mistaken for a live feed.
- CAM-08: Capture-photo action is unavailable unless explicitly implemented and authorized; capture does not silently upload.

## 7. Android lifecycle and resilience tests

- LIFE-01: App moves to background during preview; behavior matches documented DAT/Android restrictions and visible status remains truthful.
- LIFE-02: Screen locks during preview; verify whether session continues or stops, and document the supported behavior.
- LIFE-03: App process is killed; no claim of persistent capture; resources recover safely on relaunch.
- LIFE-04: Phone rotates or UI recreates; no duplicate session or stream is created.
- LIFE-05: Bluetooth/Wi-Fi/cellular transitions are tested independently; do not infer a transport capability not documented by Meta.
- LIFE-06: Low battery, thermal pressure, and memory pressure produce safe degradation and clear status.
- LIFE-07: Repeated connect/preview/stop/disconnect cycles do not leak resources or leave camera indicators active.

## 8. Privacy and security acceptance

- PRIV-01: Camera/session state is unmistakably visible to the app user.
- PRIV-02: An immediate stop action is available whenever capture/preview is active.
- PRIV-03: No frame is transmitted to a backend during the local-preview milestone.
- PRIV-04: No credentials or tokens are present in source control, logs, screenshots, crash reports, or test artifacts.
- PRIV-05: Test logs minimize sensitive data; sample frames are synthetic or approved test content.
- PRIV-06: Any later transmission requires a separate explicit user action/consent, authenticated TLS, documented retention, access control, cancellation, and deletion behavior.
- PRIV-07: Workplace/customer deployment remains blocked pending review of applicable recording, privacy, employment, notice, consent, biometric, and retention obligations.

## 9. Test sequence and release gates

1. Build the unmodified official Meta CameraAccess sample on the workstation.
2. Run the sample's MockDeviceKit flow and record simulated results.
3. Create the Collective Vision Gradle project using current official sample configuration.
4. Add and pass pure Kotlin state-reducer unit tests.
5. Integrate the smallest DAT connection/session path.
6. Pass simulated permission, connection, session, and camera lifecycle tests.
7. Install on the target Android phone and repeat supported tests.
8. Pair physical Ray-Ban Meta Gen 2 and pass live preview and stop/disconnect tests.
9. Conduct security/privacy review before any backend upload or workplace pilot.

**Release gate:** Do not mark the first milestone Verified until physical glasses-to-Android live preview and safe stop/disconnect behavior pass with recorded evidence. Mock-device success, a clean compile, or a repository commit alone is insufficient.

## 10. Current blockers and ownership

- **Workstation/build environment:** Robbie has been asked in GitHub issue #7 to confirm whether he can provide or arrange a computer with Android Studio, JDK 17+, and Android SDK 36+, and to build the official sample. Issue #7 is open; assignment/notification is not confirmed.
- **Meta developer registration and credentials:** requires an authorized human; credentials must remain outside the repository and chat.
- **Physical hardware:** Ray-Ban Meta Gen 2 availability and test readiness remain to be confirmed.
- **Android implementation:** continue design, source review, and test preparation; do not claim a build or hardware validation before it occurs.

Issue: https://github.com/TheCollectiveMind364/Future-Endeavors/issues/7
Official sample: https://github.com/meta/meta-wearables-dat-android/tree/main/samples/CameraAccess
