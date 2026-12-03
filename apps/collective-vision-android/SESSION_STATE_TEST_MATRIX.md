# Collective Vision — Session State Test Matrix

**Purpose:** Turn the approved first-screen lifecycle into explicit, repeatable tests for the Kotlin reducer and the eventual Meta DAT adapter.

**Status:** Reducer unit-test source has been added on the feature branch. Tests have not yet been executed; do not treat this matrix as passed.

## State model under test

The current provider-neutral reducer defines these states:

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

- App launch shows Disconnected and camera inactive.
- Open Eyes starts connection only; it never starts preview.
- Start Vision is enabled only after connection and session are confirmed.
- Preview-active state is visibly and accessibly indicated.
- Pause Vision stops frame delivery, not merely the display surface.
- Close Eyes performs stop-preview → end-session → disconnect.
- A teardown error remains visible until the SDK confirms the resulting state.
- No audio, recording, cloud upload, AI analysis, or background capture occurs in this first milestone.

## Execution requirements

- Reducer unit-test source is present under app/src/test; run it once a verified Android toolchain is available.
- Run unit tests and record the exact Gradle task and result.
- Add adapter tests with a fake DAT boundary for success, denial, unavailable device, timeout, duplicate callbacks, and teardown failure.
- Run MockDeviceKit tests separately from physical Ray-Ban Meta Gen 2 tests.
- Record commit SHA, app/build variant, Android version, DAT SDK version, test device, and test result.
- Never label this specification as passed until tests have actually run.

## Current boundary

The Gradle project, launcher manifest, Compose first screen, and reducer unit-test source are present on the feature branch. No Gradle wrapper, Meta DAT adapter, app build, installed APK, physical glasses pairing, or live preview is claimed. The first build milestone is a verified build and test run, followed by validation of Meta's unmodified CameraAccess sample.
