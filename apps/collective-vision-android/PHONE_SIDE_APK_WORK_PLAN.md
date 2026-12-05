# Collective Vision — Phone-Side Work Plan and APK Handoff

**Purpose:** Keep development moving from the owner's Android phone while Robbie handles Meta glasses access, pairing, and physical-device validation.

**Scope:** Prepare the Android inventory prototype and its installable APK path. This document does not claim that the debug APK is a production release.

## Ownership split

### Owner / phone-side work
The owner can use the Android phone and GitHub mobile/web interface to review the app, inspect build artifacts, and perform the final install/runtime checks after package identity and signing compatibility are confirmed.

### Robbie / workstation and glasses handoff
Robbie owns or coordinates:
1. Access to a supported Android development workstation and a Mac/Xcode workstation for the separate iOS app.
2. Meta developer setup, glasses pairing, Developer Mode, and physical device eligibility checks.
3. Validation of the official Meta CameraAccess sample and current DAT SDK requirements.
4. Local Android/iOS device testing and reporting build logs without exposing credentials.
5. Production signing and distribution planning after explicit approval.

This handoff does not authorize purchases, credential sharing, or changes to Robbie's projects.

## APK build path and current status

A standalone Gradle Android project and GitHub Actions debug-build workflow exist under `apps/collective-vision-android/`. The latest verified Android workflow run [47480948105](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/47480948105) passed unit tests, assembled the debug APK, and uploaded the `collective-vision-android-debug` artifact.

The current project uses application ID `com.collective.vision`, version `0.1.0` / versionCode `1`, minSdk 31, and targetSdk 36. These values describe this standalone prototype and are not proof that it shares identity or signing with any APK previously installed on the phone. Before an update install, compare the old and new package IDs and signing-certificate fingerprints. If either differs, Android will treat it as a separate app or reject an in-place update; do not uninstall an existing app just to force an update without first protecting its data.

The CI artifact is a debug/test build, not a production-signed release. It has not been verified on the owner's physical phone. Robbie still owns workstation/Meta DAT integration and physical-glasses validation.

## Installation acceptance

1. Confirm file origin and build commit.
2. Confirm APK package ID, version, build variant, and signing certificate fingerprint.
3. Install only if Android identifies the expected app and signer.
4. Launch and confirm inventory, pending approvals, and vendor schedules are available.
5. Verify data survives force-stop/relaunch.
6. Validate barcode scanning on the actual phone.
7. Record non-sensitive errors and the exact build commit if anything fails.

## Security and release gates

- Never commit Meta application IDs/client tokens, signing keys, passwords, or private credentials.
- Keep signing keys outside the repository and restrict access.
- Do not install APKs from unknown or unverified sources.
- No recording, microphone/audio, cloud upload, AI analysis, or background capture in the initial prototype unless separately approved and documented.
- A successful APK build does not prove glasses pairing, DAT authorization, or live camera streaming.
- MockDeviceKit success and physical-glasses success must be recorded as different test results.
- The owner retains final approval for scope, credentials, signing, distribution, spending, and deployment.

## Current status

**Android inventory app:** CI build and tests pass; physical-device installation and data-retention validation remain outstanding.

**iOS prototype:** Xcode simulator build and tests pass in GitHub Actions; Robbie still needs local Mac/Xcode and physical iPhone validation.

**Glasses integration:** Not implemented or verified. Robbie owns the official Meta SDK and physical-glasses work.

