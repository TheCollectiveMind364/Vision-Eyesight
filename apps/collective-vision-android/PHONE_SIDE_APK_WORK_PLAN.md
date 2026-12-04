# Collective Vision — Phone-Side Work Plan and APK Handoff

**Purpose:** Keep development moving from the owner's Android phone while Android/Meta device validation is handled by an assigned tester when credentials or hardware are available.

**Scope:** Build and validate the Android companion app and its installable APK path. The feature branch now contains the Gradle project, Hive Pulse Compose screen, and Meta Wearables DAT integration. APK/build verification is still pending.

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

### Assigned Android / glasses validation
The assigned Android/Meta integration tester owns or coordinates:
1. Meta developer setup, glasses pairing, Developer Mode, and physical device eligibility checks.
2. Access to a supported Android development workstation, or an agreed remote build environment.
3. Android Studio/JDK/SDK/Gradle setup and validation of the official Meta CameraAccess sample.
4. Review the native Android Gradle project and DAT integration already on the feature branch.
5. Configure Meta app credentials locally when needed, without committing secrets.
6. Validate MockDeviceKit and physical Ray-Ban Meta Gen 2 separately.
7. Report runtime logs and environment versions without exposing credentials.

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
- Android application ID: `com.collective.vision` (confirm it matches the Meta Developer Center app registration)
- Initial build: debug/test APK
- Minimum Android version: API 31, aligned with Meta's current CameraAccess sample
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

## APK build path and current limitation

The repository now contains a complete Gradle Android app module, launcher manifest, Meta DAT 1.1.0 dependencies, registration/session/camera-stream integration, and a GitHub Actions workflow. The workflow runs `testDebugUnitTest assembleDebug` and uploads a debug APK only after success. The DAT integration build is currently awaiting CI verification, so no installable APK is claimed yet.

The owner's phone can review and install a verified APK; CI supplies the Android build toolchain. Meta app credentials belong only in the ignored local `apps/collective-vision-android/local.properties` file or approved secret storage, never in commits or logs.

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

- [ ] Confirm CI build and unit-test result for the current PR head.
- [ ] Configure Developer Mode or valid app credentials privately; do not send secrets in chat or commit them.
- [ ] Install the verified debug APK and report commit SHA, package ID, version, and result.
- [ ] Test registration/session lifecycle with Meta MockDevice.
- [ ] Validate camera permission and preview frames with physical Ray-Ban Meta Gen 2 when available.
- [ ] Confirm preview frame layout, color, and performance on target hardware.

## Current status

**The Android app and Meta DAT integration are present on feature/collective-vision-android-foundation and submitted for review.** The current CI build/test run is pending; APK installation, Meta MockDevice validation, and physical-glasses validation remain outstanding. No successful DAT-integrated build, passing test, or device test is claimed by this document.
