# Collective Vision — Phone-Side Work Plan and APK Handoff

**Purpose:** Keep development moving from the owner's Android phone while Android/Meta device validation is handled by an assigned tester when credentials or hardware are available.

**Scope:** Build and validate the Android companion app and its installable APK path. The feature branch contains the Gradle project, Compose screen, Meta Wearables DAT integration, and a committed Gradle 8.13 wrapper. Workflow run #44 passed on commit `bb0946d25ec9ca1bef7b6598b4706cc26e8b61de` and uploaded a debug APK. Later commits require their own successful workflow. Device-level acceptance remains outstanding.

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

### P2 — First screen implemented
The owner-approved first screen is implemented with these controls:
- App title: Collective Vision; product identity: Powered by The Hive
- **Open Eyes** — Meta AI authorization/registration
- **Start Vision** — create the glasses session and start preview after camera permission
- **Pause Vision** — stop the camera capability while retaining the session
- **Close Eyes** — end the active device session while retaining Meta AI app authorization
- Always-visible **STOP VISION** control, enabled only when preview is confirmed active

**Output:** Compose screen and DAT lifecycle integration on the feature branch; device behavior still requires validation.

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

The repository contains a complete Gradle Android app module, launcher manifest, Meta DAT 1.1.0 dependencies, registration/session/camera-stream integration, a pinned Gradle 8.13 wrapper, and a GitHub Actions workflow. CI uses `./gradlew testDebugUnitTest assembleDebug` and uploads a debug APK only after success. Workflow run #44 passed on commit `bb0946d25ec9ca1bef7b6598b4706cc26e8b61de`; use an APK only when its workflow matches the exact commit under test.

The owner's phone can review and install a verified APK; CI supplies the Android build toolchain. For Developer Mode, Meta requires `mwdat_application_id=0` and `mwdat_client_token=0`; the Gradle defaults now supply these values. For a registered app, keep the actual credentials only in the ignored local `apps/collective-vision-android/local.properties` file or approved secret storage, never in commits or logs.

## Security and release gates

- Never commit Meta application IDs/client tokens, signing keys, passwords, or private credentials.
- Keep signing keys outside the repository and restrict access.
- Do not install APKs from unknown or unverified sources.
- Do not request broad permissions just because the upstream sample does; justify each permission against implemented features.
- No recording, microphone/audio, cloud upload, AI analysis, or background capture in the initial APK unless separately approved and documented.
- A successful APK build does not prove glasses pairing, DAT authorization, or live camera streaming.
- MockDeviceKit success and physical-glasses success must be recorded as different test results.
- The owner retains final approval for scope, credentials, signing, distribution, spending, and deployment.

## Android / glasses validation checklist

- [x] Confirm CI build and unit-test result for the current PR head.
- [ ] Configure Developer Mode or valid app credentials privately; do not send secrets in chat or commit them.
- [ ] Install the verified debug APK and report commit SHA, package ID, version, and result.
- [ ] Test registration/session lifecycle with Meta MockDevice.
- [ ] Validate camera permission and preview frames with physical Ray-Ban Meta Gen 2 when available.
- [ ] Confirm preview frame layout, color, and performance on target hardware.

## Current status

**The Android app and Meta DAT integration are present on feature/collective-vision-android-foundation and submitted for review.** Workflow run #44 passed on commit `bb0946d25ec9ca1bef7b6598b4706cc26e8b61de`; later commits require their own successful build. Installation, Meta MockDevice validation, and physical-glasses validation remain outstanding.
