# Robbie — Collective Vision iPhone Primary/Admin Setup Guide

**Audience:** Robbie  
**Device:** Your iPhone  
**App:** Collective Vision  
**Intended role:** Primary Node / Admin Client  
**Repository:** https://github.com/TheCollectiveMind364/Vision-Eyesight

## Current release status

This is the handoff procedure for the iPhone build. It does **not** mean a TestFlight build or live admin enrollment is ready today.

The current source includes:
- A native SwiftUI iPhone app with a Hive control screen.
- Device-specific bearer credentials stored in iOS Keychain.
- A device-specific Ed25519 signing identity stored in Keychain; the private key stays on the iPhone.
- A public-key display for trusted backend provisioning.
- Signed Hive messages, inbox retrieval, acknowledgements, and encrypted offline retry queue.
- Primary-admin node listing and approve/revoke controls, subject to backend authorization.

The project team is validating the restored iOS client and signed acknowledgement API in pull request #41. Do not install an unofficial or simulator build. The project team must first confirm the PR checks pass, merge the approved code, produce a signed iPhone release, and send you the official TestFlight invitation.

**Do not uninstall your current app or erase local app data.** Existing inventory is stored locally and may be lost if you remove the app.

## Your role

Your iPhone is designated the **Primary Node / Admin Client**. James's Android app is intended to be a separately authenticated **Secondary Node**.

The backend assigns the role. The app cannot make itself an administrator by changing a local setting. The iPhone is an admin interface, not an always-on server; the Render service is responsible for backend availability and message routing.

## Step 1 — Install the official iPhone build

When the project team confirms release readiness:

1. Open the TestFlight invitation sent by the project team.
2. Confirm the app is named **Collective Vision** and that the invitation is Apple's TestFlight flow.
3. Install Apple's TestFlight app if needed.
4. Accept the Collective Vision invitation and install the offered build.
5. Keep any existing Collective Vision installation until the team confirms whether an in-place update is supported and whether local data needs to be preserved.
6. Open the app and verify the Collective Vision branding.
7. Record the app version and build number.

Do not install an IPA from an unknown file-sharing link or bypass an iOS developer/signing warning.

## Step 2 — Generate this iPhone's public signing identity

After the official release is installed:

1. Open Collective Vision.
2. Open the **Hive** tab.
3. The screen should show the Hive node identity area.
4. Enter the node ID supplied by the project owner and the one-time/per-device bearer token supplied privately by the project owner.
5. Tap **Save credentials and connect**.
6. The app creates or loads this iPhone's Ed25519 signing identity in Keychain and displays the **Public Ed25519 key**.
7. The first connection may fail until the project owner registers this public key on the backend. That is expected during initial provisioning; do not repeatedly change credentials.
8. Send the displayed public key to James so the trusted node registry can be provisioned.

The public key is not a secret. The private signing key never leaves your iPhone. Do not export or send the private key.

## Step 3 — Backend provisioning by the project owner

The project owner must add the iPhone to the trusted Render Hive configuration after receiving the public key. This is an owner/operator task, not something Robbie should attempt in the app.

The owner must:
1. Confirm the exact node ID and intended tenant.
2. Add the iPhone's public Ed25519 key to the node configuration.
3. Assign the iPhone the `primary_admin` role and only the required capabilities.
4. Add the matching per-device bearer token to the server's secret environment configuration.
5. Keep all bearer tokens and private credentials out of GitHub, source files, screenshots, and ordinary group messages.
6. Restart/redeploy the service if required by its configuration and verify the node is active.
7. Confirm the service is using a suitable persistent database before treating any messages or audit records as durable.

The current staging service reads `HIVE_NODES_JSON` and `HIVE_NODE_TOKENS_JSON` from its environment. The iPhone app currently targets the staging Hive endpoint. These are staging/provisioning details, not a claim that production hosting or durable database storage is complete.

## Step 4 — Confirm Primary/Admin status

After the project owner confirms that the iPhone's public key and token are provisioned:

1. Return to the Hive tab.
2. Tap **Refresh node status**.
3. Wait for the backend response.
4. Confirm the role reads **PRIMARY / ADMIN** and the status is active.
5. Confirm the device signing identity is displayed.
6. Confirm the connected node registry appears.
7. Send James the app version, node ID, and the displayed role/status.

A local label by itself is not proof. The successful heartbeat and admin-node-list response from the trusted backend are the verification.

## Step 5 — Verify the Android Secondary Node

After James's Android device has its own distinct identity and token:

1. Confirm the iPhone appears as **PRIMARY / ADMIN**.
2. Confirm the Android device appears as **SECONDARY** with a different node ID.
3. If the Android node is pending, use **Approve node** only after confirming it is the expected device.
4. Send a harmless test message to the Android node.
5. Confirm the Android device receives it and sends an acknowledgement.
6. Confirm the iPhone inbox/status reflects the result.
7. Test a short network interruption and verify that an unsent message is clearly marked as queued, then retries after reconnection.

Do not approve unknown devices. Do not share the iPhone's token or private signing key with Android.

## Troubleshooting

If setup fails, stop and report:
- iPhone model and iOS version.
- Collective Vision app version/build.
- Node ID (not the bearer token).
- The step you were performing.
- Exact error text and approximate time.
- Whether the project owner has confirmed backend provisioning.

A screenshot must hide bearer tokens, invitation codes, personal notifications, and other secrets.

Never send:
- Apple Account password or iPhone passcode.
- Apple two-factor authentication codes.
- Bearer tokens, private keys, signing certificates, or recovery codes.
- A screenshot that exposes secret values.

## Data and reinstall precautions

- Inventory data is currently local to each phone.
- Do not uninstall the app unless the project team has confirmed the required backup/export and data migration steps.
- Clearing Hive credentials from the Hive screen clears the saved bearer credentials and pending unsent outbox, but the registered signing identity is intentionally retained.
- If a phone is lost or a token is exposed, the project owner must revoke the node and rotate its credentials through the approved process.

## Official project references

- Repository: https://github.com/TheCollectiveMind364/Vision-Eyesight
- iOS app source: https://github.com/TheCollectiveMind364/Vision-Eyesight/tree/main/apps/collective-vision-ios
- Primary iPhone / platform parity architecture: https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/main/docs/COLLECTIVE_VISION_PRIMARY_IPHONE_AND_PLATFORM_PARITY.md
- iOS wearables developer setup: https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/main/docs/ios_dat_setup.md
- iOS simulator build workflow: https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/main/.github/workflows/collective-vision-ios.yml
- Apple TestFlight overview: https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/

## Release gates still owned by the project team

- [ ] Pull request #41 merged after all required reviews/checks pass.
- [ ] iOS simulator build and tests pass on the merged main commit.
- [ ] Apple Developer Program membership, App Store Connect app record, and signing team are configured.
- [ ] TestFlight archive is signed, uploaded, processed, and available to the intended tester.
- [ ] Physical iPhone installation and first-launch smoke test pass.
- [ ] Backend node provisioning and persistent storage are verified.
- [ ] Robbie's Primary/Admin role is confirmed by a successful backend heartbeat and admin list request.
- [ ] Android Secondary identity is provisioned and a signed message/acknowledgement round trip passes.
- [ ] Local data backup/migration instructions are supplied before any uninstall.

**Status:** Updated handoff procedure committed on the iOS restoration PR. Robbie should wait for the official TestFlight invitation and owner-issued per-device credentials.
