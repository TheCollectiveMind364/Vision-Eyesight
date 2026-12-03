# Collective Vision — Phone-Side Work Plan and APK Handoff

**Purpose:** Keep Android work moving from the owner's phone while glasses pairing and physical-device validation remain a separate handoff.

## Current owner-side progress

The feature branch now contains a native Gradle project configuration, launcher manifest, Compose Hive Pulse screen, and reducer unit-test source. These changes are submitted for review in the associated pull request. Build and test execution are not yet verified.

The first screen is owner-approved:
- App name: Collective Vision
- Product identity: Powered by The Hive
- Main action: Open Eyes
- Preview action: Start Vision
- Pause action: Pause Vision
- Teardown action: Close Eyes
- Always-visible STOP VISION control, enabled only when preview is confirmed active

## Owner / phone-side work

The owner can review the UI and PR, confirm the phone profile, review permissions/privacy behavior, and install a verified APK once a build is produced.

## Robbie / workstation and glasses handoff

Robbie owns or coordinates:
1. Meta developer setup, glasses pairing, Developer Mode, and physical device eligibility checks.
2. A supported Android workstation or approved remote build environment.
3. Validation of Android Studio/JDK/SDK/Gradle versions against Meta's official CameraAccess sample.
4. Validation of the current DAT SDK and integration requirements.
5. DAT adapter implementation and camera preview integration using official supported APIs.
6. Debug/release APK generation, signing, and installation testing.
7. Separate MockDeviceKit and physical Ray-Ban Meta Gen 2 test reports.

This handoff does not authorize purchases, account ownership changes, credential sharing, or scope changes.

## APK identity and compatibility

- Display name: Collective Vision
- Proposed application ID: com.collective.vision; verify uniqueness and Meta registration requirements before release.
- Configured minSdk is provisional and must be checked against the official DAT sample before integration.
- Initial distribution should remain private testing only.
- Do not commit Meta credentials, tokens, passwords, or signing keys.

## Installation acceptance

For any delivered APK:
1. Verify source repository, branch, commit, package ID, version, build variant, and signer fingerprint.
2. Use Android's normal security protections and install only from a trusted, verified source.
3. Confirm the app opens disconnected without glasses.
4. Confirm no camera/session starts automatically.
5. Record install/runtime results against the exact build.

## Current limitations

The branch does not claim a Gradle build, passing tests, APK, Meta authorization, glasses pairing, or live preview. The Gradle wrapper is not included. A compatible build workstation or approved CI runner is still needed for actual build/test verification.
