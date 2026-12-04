# Collective Vision — Session State Test Matrix

**Purpose:** Keep the provider-neutral reducer tests and Meta DAT adapter/runtime acceptance checks explicit and repeatable.

**Status:** Reducer unit-test source and the DAT registration/session/camera-stream path are present. Earlier integration commits passed the configured CI unit-test/build job. The latest recorded PR-head run was cancelled before checkout, so it provides no build or test result. Device-level acceptance tests are not yet performed.

## State model under test

The provider-neutral reducer test model defines these states. The live Android screen currently observes Meta SDK registration, `DeviceSessionState`, and `StreamState` directly; the reducer remains separately tested as a provider-neutral lifecycle contract.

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

Each positive test should assert exact state equality, not only a display label.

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

The current reducer moves to `Failed(message)` on an operation failure, but it does not define recovery transitions out of `Failed`. Before implementation, specify and test:

1. Whether a failed operation preserves the last confirmed connection/session/preview facts separately from the error.
2. How cleanup is requested after failure, and how the UI distinguishes cleanup pending from confirmed disconnection.
3. Which failures may be retried safely and which require a full teardown/reconnect.
4. How a late callback from an old session is prevented from changing the state of a newer session.
5. How duplicate or out-of-order SDK callbacks are ignored or surfaced.

Do not solve these cases by optimistically displaying Connected, Preview active, or Disconnected.

## UI acceptance checks

- App launch shows no active session and camera inactive (source implemented; runtime check pending).
- Open Eyes launches Meta AI authorization only; it does not start preview (source implemented; runtime check pending).
- Start Vision creates a device session and requests DAT camera permission before streaming (source implemented; runtime check pending).
- Preview frames are converted from SDK-decoded YUV and shown in the screen (frame layout/performance validation pending).
- Pause Vision / STOP VISION stop the camera capability while retaining the session (runtime check pending).
- Close Eyes ends the active device session while retaining Meta AI app authorization; it must not request app unregistration (runtime check pending).
- Errors must not imply a connection or preview state that the SDK has not confirmed.
- No audio, recording, cloud upload, AI analysis, or background capture is implemented.

## Execution requirements

- Reducer unit-test source is present under app/src/test. The CI job runs `gradle -p apps/collective-vision-android testDebugUnitTest assembleDebug`.
- Earlier integration commit `cf82abf31d2ba555201ce928a1fac61e678bf4e8` passed the configured build/test job and uploaded a debug APK (workflow run 47265554231). The latest recorded PR-head run (workflow run 47277241899) was cancelled during checkout; no APK was produced. A successful run for the current PR head is required before its artifact is considered current.
- Add adapter tests with a fake DAT boundary for success, denial, unavailable device, timeout, duplicate callbacks, and teardown failure.
- Run Meta MockDevice tests separately from physical Ray-Ban Meta Gen 2 tests.
- Record commit SHA, app/build variant, Android version, DAT SDK version, test device, and test result.
- Never label this specification as passed until tests have actually run.

## Current boundary

The Gradle project, launcher manifest, Compose first screen, Meta DAT 1.1.0 registration/session/camera-stream path, and reducer unit-test source are present on the feature branch. Earlier CI runs passed and produced an APK for an earlier commit; the latest recorded PR-head CI run was cancelled before checkout, and all device-level tests remain outstanding. No installed APK, MockDevice test, physical-glasses pairing, or successful live preview is claimed.
