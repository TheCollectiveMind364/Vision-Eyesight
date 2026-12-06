# Robbie — Collective Vision iPhone Primary/Admin Setup Guide

**Audience:** Robbie  
**Device:** Your iPhone  
**App:** Collective Vision  
**Intended role:** Primary Node / Admin Client  
**Repository:** https://github.com/TheCollectiveMind364/Vision-Eyesight

## Read this first — current readiness

This guide prepares you for a controlled self-service setup. It does **not** mean the iPhone app is currently ready to install or enroll.

As of the repository state checked for this guide:
- The SwiftUI iOS app source exists at `apps/collective-vision-ios/`.
- The app has local inventory/vendor-planning features and a simulated glasses adapter.
- The iOS Hive client, live node enrollment, and backend-verified admin assignment are not yet complete.
- No physical iPhone installation or two-device Hive exchange has been verified.
- The repository contains an iOS simulator build/test workflow, but that is not an installable iPhone release.
- The app's suggested bundle ID is not confirmed as registered to an Apple Developer team.

**Do not delete an existing working app or erase local app data yet.** Wait until the project team provides a verified TestFlight invitation or signed release build and explicitly confirms the migration/reinstall steps. Simulator success alone is not sufficient.

## What your role means

Your iPhone is designated the **Primary Node / Admin Client** in the Collective Vision architecture. The Android app is a separate Secondary Node. The backend must verify and assign the role; the app must not grant itself admin access based only on a setting stored on the phone.

The iPhone is an admin interface, not the always-on server. Render-hosted services are intended to handle durable routing and backend availability when the iOS app is suspended.

## Before installation

You will need:
1. An iPhone compatible with the minimum iOS version stated in the release notes.
2. A working internet connection.
3. An Apple ID able to accept a TestFlight invitation, if TestFlight is used.
4. A project-issued enrollment invitation or one-time enrollment code delivered to you through a private, approved channel.
5. The release version and checksum/build identifier supplied by the project team.

Do not use a code, password, API key, or link sent in a public repository issue, public chat, or this document. Do not share your Apple ID password, device passcode, or two-factor authentication code with anyone.

## Installation — only after a release is confirmed ready

1. Ask the project team for the official TestFlight invitation or official App Store distribution link. Do not install an IPA from an unknown file-sharing site.
2. Open the invitation on your iPhone and confirm that the app name and publisher match the release announcement.
3. Install the offered Collective Vision build.
4. Open the app and review its privacy permissions. Grant only permissions needed for the feature you are actively testing. Camera/wearables permissions should remain off until you intentionally start that feature.
5. Keep the previous app installed until the team confirms whether the new build supports an in-place upgrade. If a clean reinstall is specifically required, first confirm whether any local inventory or other data must be exported; uninstalling may erase app-local data.
6. Record the displayed app version/build number and send it to the project team.

If iOS displays an untrusted developer, invalid invitation, unavailable build, or signing error, stop and send a screenshot of the exact message. Do not bypass device security settings.

## Primary/Admin enrollment — only after the backend enrollment feature is released

1. Open Collective Vision while connected to the internet.
2. Choose the official **Enroll this iPhone** or equivalent action supplied in the release notes. If no enrollment action is visible, stop; do not attempt to create an admin role manually.
3. Obtain a fresh, single-use enrollment invitation from the project team through the agreed private channel.
4. Enter or open the invitation only inside the official app flow. Check that the displayed project/environment is the expected Collective Vision environment.
5. Review the requested permissions and device identity details. Approve only if they match the release instructions.
6. Complete any iOS authentication prompt locally on your device. Never send the device passcode or Apple two-factor code to the project team.
7. Wait for the backend confirmation that this iPhone is registered as **Primary/Admin**. A label shown only by the phone is not proof of server-side authorization.
8. Confirm that the app shows a connected/registered state and an identifiable node ID. Share the node ID and status with the project team; do not share private keys or secret tokens.
9. If enrollment fails, do not repeatedly retry with the same invitation. Report the error and request revocation/reissue of the invitation if needed.

## Verify the Android Secondary Node

After both devices have been separately enrolled:
1. Confirm the iPhone shows its own Primary/Admin node identity.
2. Confirm the Android device has a different node identity and is shown as Secondary.
3. Send a harmless test message or health/status ping using the app's documented test action.
4. Confirm that the receiving device acknowledges it.
5. Confirm both devices recover their status after briefly losing and restoring network connectivity.
6. Report failures with timestamps, app versions, and non-sensitive error text.

Do not transfer the iPhone's credentials, private key, or admin token to Android. Each device must have its own identity and least-privilege credentials.

## Troubleshooting and support information

When reporting a problem, include:
- iPhone model and iOS version.
- Collective Vision app version/build.
- Whether you were installing, enrolling, connecting, or testing messaging.
- The exact error text and approximate time.
- A screenshot with personal notifications, email addresses, QR codes, invitation codes, and other secrets hidden.

Never send:
- Apple ID password or device passcode.
- Apple two-factor authentication codes.
- Private keys, signing certificates, provisioning profiles, API secrets, bearer tokens, or full enrollment links/codes.
- Screenshots showing secret values.

## Credential handling

**There are no access credentials in this repository document.** This is intentional. Production secrets must not be committed to Git, even in a private repository. The project team must provision a time-limited, single-use enrollment invitation and deliver it privately. Device-specific keys should be generated and stored securely on the device (for example, using iOS Keychain/Secure Enclave where supported); the backend should retain only the material required to verify the device. Lost or exposed credentials must be revocable and replaceable.

If you have not received a private enrollment invitation, you are not yet ready to enroll. Do not use placeholder values such as `YOUR_TOKEN_HERE`.

## Official project references

- iOS app source and current run notes: https://github.com/TheCollectiveMind364/Vision-Eyesight/tree/main/apps/collective-vision-ios
- Primary iPhone / platform parity architecture: https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/main/docs/COLLECTIVE_VISION_PRIMARY_IPHONE_AND_PLATFORM_PARITY.md
- iOS wearables setup (developer configuration; not an end-user enrollment guide): https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/main/docs/ios_dat_setup.md
- iOS build workflow: https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/main/.github/workflows/collective-vision-ios.yml

## Project-team release checklist

The project team must complete and communicate all of the following before asking Robbie to install:
- [ ] iOS release built and signed for a supported distribution method.
- [ ] TestFlight invitation or official distribution link verified.
- [ ] Physical iPhone installation smoke test passed.
- [ ] Backend enrollment endpoint and one-time invitation flow implemented.
- [ ] Backend confirms Primary/Admin role; client cannot self-assign it.
- [ ] Device-specific credential storage, rotation, and revocation tested.
- [ ] Android Secondary enrollment and distinct identity tested.
- [ ] Two-device message/acknowledgement test passed.
- [ ] Data backup/migration instructions supplied before any uninstall.
- [ ] Release notes identify known limitations and support contact/process.

**Status:** Self-service guide committed; release readiness and live admin enrollment remain outstanding until each checklist item is verified.
