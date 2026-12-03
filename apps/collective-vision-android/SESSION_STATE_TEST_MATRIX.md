# Collective Vision — Session State Test Matrix

**Purpose:** Define repeatable tests for the Kotlin reducer and eventual Meta DAT adapter.

**Status:** Reducer unit-test source has been added. Tests have not yet been executed; do not treat this matrix as passed.

## State model

- Disconnected
- Connected
- SessionActive
- PreviewActive
- Failed(message)

Intended lifecycle: Disconnected → Connected → SessionActive → PreviewActive → SessionActive → Connected → Disconnected.

## Positive transitions

| Starting state | Event | Expected state |
|---|---|---|
| Disconnected | DeviceConnected | Connected |
| Connected | SessionStarted | SessionActive |
| SessionActive | PreviewStarted | PreviewActive |
| PreviewActive | PreviewStopped | SessionActive |
| SessionActive | SessionEnded | Connected |
| Connected | DeviceDisconnected | Disconnected |
| Any defined state | OperationFailed(message) | Failed(message) |

The test source asserts exact state equality for the complete lifecycle and explicit failure state.

## Invalid transitions

Invalid lifecycle events must leave the current state unchanged:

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

The test source includes these cases. They protect ordered teardown: stop preview, end session, then disconnect.

## Remaining adapter/UI tests

- Preserve confirmed device/session/preview facts separately from errors where required.
- Define cleanup-pending behavior after failure.
- Test safe retry versus full teardown/reconnect.
- Prevent late callbacks from an old session changing a newer session.
- Ignore or surface duplicate and out-of-order SDK callbacks.
- Add fake-DAT adapter tests for success, denial, unavailable device, timeout, duplicate callbacks, and teardown failure.
- Test MockDeviceKit separately from physical Ray-Ban Meta Gen 2 hardware.

## Build and evidence

When a verified Android toolchain is available:
- Run ./gradlew testDebugUnitTest and record the exact result.
- Build the debug APK and record checksum and package metadata.
- Record commit SHA, build variant, Android version, DAT SDK version, test device, and test result.
- Never label this specification as passed until tests have actually run.

## Current boundary

The project foundation and Compose first screen are present in this branch. No Gradle wrapper, Meta DAT adapter, app build, installed APK, physical pairing, or live preview is claimed.
