# Collective Vision — Phone-Side Work Plan and APK Handoff

**Purpose:** Keep development moving from the owner's Android phone while Robbie handles Meta glasses access, pairing, and physical-device validation.

**Scope:** Prepare the Android application and its installable APK path. This document does not claim an APK exists or that the app has been built.

## Ownership split

### Owner / phone-side work
The owner can use the Android phone and GitHub mobile/web interface to:
1. Review and approve the app's first-milestone scope and visible UI.
2. Review repository files, report issues, and approve proposed changes.
3. Confirm app name, package/application ID proposal, icon direction, and basic screen wording.
4. Review the permission rationale and privacy/stop-control behavior.
5. Record the phone's make/model, Android version, available storage, and install restrictions.
6. Review build artifacts and installation instructions once a verified APK is produced.
7. Install a signed test APK received through an approved, trusted channel, then report install/runtime results.

The owner does not need the glasses in hand to complete these preparation and review tasks.

### Robbie / glasses and workstation handoff
Robbie owns or coordinates:
1. Meta developer setup, glasses pairing, Developer Mode, and physical device eligibility checks.
2. Access to a supported Android development workstation, or an agreed remote build environment.
3. Android Studio/JDK/SDK/Gradle setup and validation of the official Meta CameraAccess sample.
4. Creation or validation of the native Android Gradle project and DAT integration.
5. Debug/release APK generation, signing configuration, and installation testing.
6. MockDeviceKit and physical Ray-Ban Meta Gen 2 testing, reported separately.
7. Reporting build logs and environment versions without exposing credentials.

This handoff does not authorize purchases, account ownership changes, credential sharing, or changes to project scope.

## Ordered phone-side checkpoints

### P1 — Confirm the phone target
Record the actual Android device model, Android version, security patch level, and available storage. The repository currently records Motorola / Android 16 as owner-reported; confirm before setting final compatibility values.

**Output:** Confirmed test-phone profile.

### P2 — Lock the first app screen
Proposed minimum screen:
- App title: Collective Vision
- Connection state: Disconnected / Connected / Session active / Preview active / Error
- Primary action: Connect
- Session action: Start session / End session
- Preview action: Start preview / Stop preview
- Persistent, obvious Stop control while preview is active
- Short privacy note: camera preview starts only after explicit user action; no automatic upload or recording in this milestone

**Output:** Owner-approved screen and control labels.

### P3 — Lock the APK identity
Prepare, but do not silently finalize, these values:
- Display name: Collective Vision
- Proposed package ID: `com.collective.vision` (confirm uniqueness and Meta registration requirements before release)
- Initial build: debug/test APK
- Minimum Android version: must be confirmed against the selected official Meta DAT SDK/sample; do not infer solely from the phone's Android version
- Distribution: private test delivery only; no public release until security, privacy, signing, and legal review are complete

**Output:** Approved app identity and test-distribution approach.

### P4 — Define installation acceptance
When a verified APK is available:
1. Confirm file origin and build commit.
2. Confirm APK package ID, version, build variant, and signing certificate fingerprint.
3. Scan/verify the file through the device's normal security protections.
4. Install only if Android identifies the expected app and signer.
5. Launch and confirm the disconnected screen works without glasses.
6. Check that no camera/session starts automatically.
7. Capture non-sensitive error details if installation or launch fails.

**Output:** Install result tied to a specific build and commit.

## APK build path and current status

A standalone Gradle Android project and GitHub Actions debug-build workflow now exist under `apps/collective-vision-android/`. The workflow runs Android unit tests, assembles a debug APK, and uploads it as the `collective-vision-android-debug` artifact. The inventory milestone's first CI run completed successfully; later commits must be validated by their own workflow runs before their APKs are treated as install candidates.

The current project uses application ID `com.collective.vision`, version `0.1.0` / versionCode `1`, minSdk 31, and targetSdk 36. These values describe this standalone prototype and are not proof that it shares identity or signing with any APK previously installed on the phone. Before an update install, compare the old and new package IDs and signing-certificate fingerprints. If either differs, Android will treat it as a separate app or reject an in-place update; do not uninstall an existing app just to force an update without first protecting its data.

The CI artifact is a debug/test build, not a production-signed release. The owner's phone can review and install a delivered APK, but should not be treated as the local Android Studio build workstation. Robbie still owns workstation/Xcode/Meta DAT integration and physical-glasses validation.

## Security and release gates

- Never commit Meta application IDs/client tokens, signing keys, passwords, or private credentials.
- Keep signing keys outside the repository and restrict access.
- Do not install APKs from unknown or unverified sources.
- Do not request broad permissions just because the upstream sample does; justify each permission against implemented features.
- No recording, microphone/audio, cloud upload, AI analysis, or background capture in the initial APK unless separately approved and documented.
- A successful APK build does not prove glasses pairing, DAT authorization, or live camera streaming.
- MockDeviceKit success and physical-glasses success must be recorded as different test results.
- The owner retains final approval for scope, credentials, signing, distribution, spending, and deployment.

## Robbie handoff checklist

- [ ] Confirm workstation or approved remote build environment.
- [ ] Build the unmodified official Meta CameraAccess sample.
- [ ] Confirm current DAT SDK and Android minimum/target SDK values.
- [ ] Confirm app registration and credential requirements privately; do not send secrets in chat or commit them.
- [ ] Create the minimal Collective Vision Gradle project and manifest.
- [ ] Build a debug APK and report commit SHA, package ID, version, signer fingerprint, and build result.
- [ ] Test install and launch on the owner's Motorola Android 16 phone, if available.
- [ ] Test MockDeviceKit separately.
- [ ] Pair and test physical glasses separately when available.

## Current status

**Phone-side preparation can proceed. APK generation and installation are blocked until a complete Android project and verified build path exist.** The physical glasses pairing work remains with Robbie. No APK, successful build, or device test is claimed by this document.
