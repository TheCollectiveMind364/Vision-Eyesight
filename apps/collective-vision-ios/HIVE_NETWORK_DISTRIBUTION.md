# The Collective — Apple Edition: Hive Network & Distribution Plan

**Status:** Architecture plan; implementation and distribution are not yet complete.
**Project boundary:** This plan and all Apple implementation belong to the independent iOS project under `apps/collective-vision-ios/`. Do not modify Robbie's source work or the Android project.
**Product goal:** A person with a compatible iPhone can install Collective Vision, sign in or create an account, and join The Hive using an invitation or an approved enrollment path.

## 1. What "send it to any compatible iPhone" means

An iOS app cannot be distributed by renaming an Android APK or by sending an unsigned IPA. Apple requires valid signing and an authorized distribution method.

Use two stages:

1. **Private beta:** distribute through TestFlight. The owner uploads a signed build to App Store Connect, creates an external tester group, and shares an invitation link. Testers install Apple's free TestFlight app, accept the invite, and install Collective Vision. Apple currently allows up to 10,000 external testers per app; the first external build must pass TestFlight App Review. TestFlight builds are temporary beta builds (up to 90 days).
2. **General availability:** submit the production app to the App Store. After Apple approves it, people with supported iPhone models and iOS versions can install it from the App Store without being individually registered as test devices.

Ad Hoc IPA distribution is not the default: it is limited to devices registered in the developer account and requires provisioning. Do not promise that a raw IPA can be sent to arbitrary iPhones and installed by tapping it.

Official Apple references:
- TestFlight overview: https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/
- Invite external testers and public links: https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers
- App distribution methods: https://developer.apple.com/documentation/Xcode/distributing-your-app-for-beta-testing-and-releases
- Ad Hoc registered-device distribution: https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices

## 2. Member onboarding experience

1. Install Collective Vision from a valid App Store or TestFlight invitation.
2. Open the app and view a short explanation of The Hive and its privacy model.
3. Sign in or create an account using the selected identity provider.
4. Enter an invitation code or follow a single-use invitation link.
5. The server validates the invitation, expiry, usage limit, and eligibility.
6. The person sees the Hive/workspace name and requested permissions before accepting.
7. The person joins with the least-privilege role assigned by the inviter or administrator.
8. The app displays the member's connection status and available Hive features.
9. The member can leave a Hive, sign out, revoke a device session, and request account/data deletion through documented flows.

Do not treat installation as automatic membership. Do not grant access merely because someone has the app or knows a workspace name.

## 3. Hive network architecture

Keep the iOS client separate from the shared network services. Android and iOS should eventually use the same documented backend APIs, but each platform keeps its own native UI and device adapters.

Suggested logical services (not yet implemented or selected):
- **Identity:** account authentication, session management, MFA/passkeys where supported.
- **Hive membership:** workspaces, invitations, roles, membership status, revocation.
- **API gateway:** authenticated, versioned API boundary for mobile clients.
- **Shared data services:** only the approved project features, with tenant/workspace isolation.
- **Audit trail:** record membership changes and consequential data changes.
- **Push notifications:** optional, permission-based notifications; never a substitute for server authorization.
- **Device registry:** optional list of a member's registered app devices and revocable sessions.

All authorization must be enforced by the server on every request. Hiding a screen or button in the app is not access control.

## 4. Security and privacy requirements

- Use TLS for network traffic and platform secure storage (Keychain) for refresh/session credentials.
- Never hard-code API secrets, signing keys, client secrets, or administrator tokens in the app or repository.
- Use short-lived access tokens and revocable refresh sessions.
- Make invitations random, expiring, single-use by default, and revocable; store only a secure hash of invitation secrets server-side where practical.
- Scope membership and data access to a Hive/workspace. Never expose one workspace's records to another.
- Apply least privilege and require explicit administrator approval for elevated roles.
- Log security-relevant events without logging passwords, tokens, camera frames, or unnecessary personal data.
- Provide account sign-out, device-session revocation, membership leave/removal, and a documented deletion/export process.
- Do not activate camera, microphone, glasses capture, upload, or background processing merely because a user joined The Hive. Request permissions only when the relevant feature is explicitly used.
- Clearly distinguish local device connection from Hive network connection and from an active camera preview.

## 5. iOS application structure

Keep the existing iOS first-screen implementation and provider-neutral glasses boundary. Add network functionality in separate modules, for example:

- `CollectiveVision/Identity/` — sign-in and account state.
- `CollectiveVision/Hive/` — workspace list, invite acceptance, membership and role presentation.
- `CollectiveVision/Networking/` — API client, request signing/auth headers, typed errors.
- `CollectiveVision/Security/` — Keychain-backed credential storage and session revocation.
- `CollectiveVision/Device/` — glasses adapter only; do not mix glasses SDK code into Hive authentication.
- `CollectiveVisionTests/` — invitation validation, auth-state transitions, authorization UI states, and failure handling.

Use a configuration file or build settings for non-secret environment values such as API base URL. Secrets belong in managed server configuration, not the client.

## 6. Compatibility and release requirements

- Define and document a minimum supported iOS version based on the SwiftUI APIs and required Meta Wearables SDK version.
- Test on the minimum supported iOS version and a current iOS release, plus representative iPhone screen sizes.
- Do not claim Meta glasses compatibility until the exact glasses model, iOS version, SDK version, permissions, and physical-device workflow have been verified.
- Configure a unique registered Bundle ID, app icon, privacy manifest as required, usage descriptions, signing team, and App Store Connect app record.
- Prepare accurate App Privacy disclosures, privacy policy, support contact, screenshots, and review notes before App Store submission.
- Use TestFlight for invited beta distribution; use App Store release for broad public installation.
- Do not commit provisioning profiles, certificates, private keys, API secrets, or signing credentials.

## 7. Implementation sequence

1. Confirm Apple Developer Program/App Store Connect ownership and access. Do not ask anyone to share passwords or private signing keys in chat or Git.
2. Confirm the intended Hive backend exists and identify its authoritative API contract. If it does not exist, design and review the backend before wiring a mobile client to an invented endpoint.
3. Agree on identity provider, workspace/membership model, roles, invite expiry, and administrator controls.
4. Implement iOS onboarding and Hive membership screens against a mocked API first.
5. Add a typed API client and secure credential storage.
6. Add backend integration only after API contracts and server authorization are verified.
7. Add automated tests for invitation, expiry, revoked membership, offline/error handling, and workspace isolation.
8. Complete privacy/security review and physical-device testing.
9. Create a signed archive and upload to TestFlight; complete external beta review.
10. Share the TestFlight public link with testers. After feedback and App Review, release through the App Store.

## 8. Acceptance criteria

- A compatible iPhone can install the app through TestFlight using an invitation link, and later through the App Store when approved.
- A new member can create/sign into an account and join a Hive only with a valid invitation or explicitly approved enrollment route.
- Expired, revoked, reused, or invalid invitations are rejected by the server.
- Members see only workspaces and records they are authorized to access.
- An administrator can revoke membership and sessions; revoked users lose server access.
- Joining the Hive does not automatically activate camera, microphone, glasses, or background capture.
- Android source and Robbie's work remain untouched by this Apple project.

## 9. Current limitations / decisions still needed

- No Hive backend endpoint or identity provider is confirmed by this document.
- No server-side invite service, account system, or role management is implemented by this document.
- No Apple Developer signing team, App Store Connect app record, or uploaded iOS build is confirmed.
- The existing iOS app is a simulator-first shell with a mock glasses adapter; real glasses support remains unverified.
- The project owner must select/confirm the backend, account model, and Apple distribution account before production integration.
