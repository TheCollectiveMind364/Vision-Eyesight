# Collective Vision — Session State Test Matrix

**Purpose:** Keep the provider-neutral reducer tests and Meta DAT adapter/runtime acceptance checks explicit and repeatable.

**Status:** Reducer unit-test source and the DAT registration/session/camera-stream path are present. Workflow run #60 passed on exact PR head `61cd4fe07fd6e8ee60fce5792fecce9f6a2ff297` and uploaded a debug APK. The owner reports that this APK downloaded, installed, and is working on the Android phone. This confirms the current APK installation/launch baseline only; device-level DAT and camera acceptance remain outstanding.

## State model under test

The provider-neutral reducer test model defines these states. The live Android screen observes Meta SDK registration, `DeviceSessionState`, and `StreamState` directly; the reducer remains separately tested as a provider-neutral lifecycle contract.

- `Disconnected`
- `Connected`
- `SessionActive`
- `PreviewActive`
- `Failed(message)`

The intended successful lifecycle is:

`Disconnected → Connected → SessionActive → PreviewActive → SessionActive → Connected → Disconnected`

## Required positive transition tests

| Starting state | Event | Expected state |
|---|---|---|
| Disconnected | DeviceConnected | Connected |
| Connected | SessionStarted | SessionActive |
| SessionActive | PreviewStarted | PreviewActive |
| PreviewActive | PreviewStopped | SessionActive |
| SessionActive | SessionEnded | Connected |
| Connected | DeviceDisconnected | Disconnected |
| Any defined state | OperationFailed(message) | Failed(message) |
| Failed(message) | ResetAfterFailure | Disconnected |

Each positive test should assert exact state equality, not only a display label. The current reducer tests cover the ordered lifecycle, explicit failure, reset-after-failure, reset no-op on healthy states, and invalid transitions.

## Required invalid-transition tests

Invalid lifecycle events must leave the current state unchanged. At minimum, test:

- Disconnected + SessionStarted
- Disconnected + PreviewStarted
- Connected + PreviewStarted
- Connected + SessionEnded
- SessionActive + DeviceDisconnected
- SessionActive + PreviewStopped
- PreviewActive + SessionStarted
- PreviewActive + SessionEnded
- PreviewActive + DeviceDisconnected
- Disconnected + DeviceDisconnected

These tests protect the required teardown order: stop preview, end session, then disconnect.

## Failure and recovery cases requiring an explicit adapter/UI decision

The provider-neutral reducer explicitly supports `ResetAfterFailure` from `Failed(message)` to `Disconnected`. It intentionally does not reset a healthy state. The reducer remains a provider-neutral contract; the live Android screen currently maps DAT session states directly to `VisionSessionUiState`.

Before relying on recovery behavior in the DAT adapter, specify and test:

1. Whether a failed operation preserves the last confirmed connection/session/preview facts separately from the error.
2. How cleanup is requested after failure, and how the UI distinguishes cleanup pending from confirmed disconnection.
3. Which failures may be retried safely and which require a full teardown/reconnect.
4. How a late callback from an old session is prevented from changing the state of a newer session.
5. How duplicate or out-of-order SDK callbacks are ignored or surfaced.

Do not solve these cases by optimistically displaying Connected, Preview active, or Disconnected.

## UI acceptance checks

- App launch shows no active session and camera inactive (source implemented; phone launch smoke test reported successful).
- Open Eyes launches Meta AI authorization only; it does not start preview (source implemented; DAT runtime check pending).
- Start Vision creates a device session and requests DAT camera permission before streaming (source implemented; DAT runtime check pending).
- Preview frames are converted from SDK-decoded YUV and shown in the screen (frame layout/performance validation pending).
- Pause Vision / STOP VISION stop the camera capability while retaining the session (DAT runtime check pending).
- Close Eyes ends the active device session while retaining Meta AI app authorization; it must not request app unregistration (DAT runtime check pending).
- Errors must not imply a connection or preview state that the SDK has not confirmed.
- No audio, recording, cloud upload, AI analysis, or background capture is implemented.

## Execution requirements

- Reducer unit-test source is present under app/src/test. CI runs `./gradlew testDebugUnitTest assembleDebug` from `apps/collective-vision-android/`.
- Workflow run #60 passed the configured build/test job on commit `61cd4fe07fd6e8ee60fce5792fecce9f6a2ff297` and uploaded the matching debug APK.
- The owner reports successful installation and operation of that current-head APK on the Android phone; this is not a DAT/glasses acceptance result.
- Add adapter tests with a fake DAT boundary for success, denial, unavailable device, timeout, duplicate callbacks, and teardown failure.
- Run Meta MockDevice tests separately from physical Ray-Ban Meta Gen 2 tests.
- Record commit SHA, app/build variant, Android version, DAT SDK version, test device, and test result.
- Never label device acceptance as passed until tests have actually run.

## Current boundary

The Gradle project, launcher manifest, Compose first screen, Meta DAT 1.1.0 registration/session/camera-stream path, reducer unit-test source, and pinned Gradle 8.13 wrapper are present on the feature branch. CI run #60 passed and produced a debug APK for commit `61cd4fe07fd6e8ee60fce5792fecce9f6a2ff297`; the owner reports that this APK installs and runs on the Android phone. MockDevice testing, physical-glasses pairing, and successful live preview remain outstanding.
