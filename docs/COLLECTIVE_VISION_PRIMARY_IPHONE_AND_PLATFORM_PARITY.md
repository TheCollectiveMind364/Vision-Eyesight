# Collective Vision — Unified Node Roles and Cross-Platform Parity

**Decision (updated December 12, 2026):** The user's Android phone and signed-in account are the Primary Node and designated operator/admin device. The iOS app is the Client / Secondary Node. Both are part of one Collective Vision system and repository.

**Previous designation (superseded):** Robbie's iPhone was previously recorded as Primary Node / Admin Client. This document and related provisioning guides are updated to reflect the operator's confirmed preference for the Android device as Admin.

**Scope:** This decision applies to the complete repository. New shared features, protocol changes, node workflows, and user-facing capabilities must be implemented or explicitly tracked on both iOS and Android. Do not treat the iOS and Android applications as separate products or workstreams.

## Roles

| Component | Role | Responsibility |
|---|---|---|
| User's Android app (this phone) | Primary Node / Admin | Primary operator interface, node enrollment approval, policy and configuration management, system status, and coordination of approved nodes |
| iOS app | Client / Secondary Node | Authenticated participant, capture (glasses/phone), status reporting, permitted messages and tasks, and parity with shared user-facing features |
| Render Hive service | Backend gateway / service host | Always-on API, authenticated message routing, durable acknowledgements, node registry integration, and health monitoring |
| Other approved devices | Secondary Nodes | Participate only after explicit enrollment, approval, and scope assignment |

The Android phone is the primary administrative authority in the product workflow; it is not assumed to be an always-on server. Mobile apps may suspend while backgrounded, so durable routing, queues, and service availability remain backend responsibilities. The Admin device can administer the system when online and can resume/reconcile state after reconnecting.

## Cross-platform parity rule

Every new shared capability must have:
1. A platform-neutral protocol and behavior contract.
2. An iOS implementation in `apps/collective-vision-ios/`.
3. An Android implementation in `apps/collective-vision-android/`.
4. Equivalent user-visible status, permission boundaries, error states, and recovery behavior.
5. Tests for both platforms and shared protocol/backend tests where applicable.
6. A parity entry in the platform feature matrix before the work is considered complete.

If a platform-specific capability cannot be matched immediately, document the gap and do not claim feature parity. Platform-native implementation details may differ, but observable behavior and security rules must agree.

## Admin and enrollment model

- Give the Android app a stable node identity and a distinct admin role through a trusted enrollment process.
- The iOS app receives a separate node identity and a secondary / client role.
- Role assignment is performed by the trusted registry/backend, not by trusting a client-supplied role string.
- Admin actions require authenticated operator authorization and auditable approval.
- The Admin role must not grant unrestricted remote execution, arbitrary shell/SQL access, or bypass of app-level approvals.
- Each node receives only its own credentials and minimum required scopes. Never copy private keys or admin tokens between devices.
- Use synthetic identities and data for integration tests until secure production enrollment and key management have been reviewed.

## Integration sequence

1. Preserve the existing iOS and Android application behavior while adding a thin, optional Hive client adapter to each app.
2. Define the same node registration, heartbeat, message, acknowledgement, reconnect, and revocation behavior for both clients.
3. Implement and test backend registry and authorization for a Primary/Admin Android node and Secondary iOS node.
4. Add Android admin screens/actions for approving and monitoring nodes, with explicit confirmation and audit records.
5. Add iOS client-node status, message exchange, and permission-aware task handling.
6. Test two-node exchange with synthetic identities, invalid signatures, expired/replayed messages, revoked nodes, offline queues, and reconnect.
7. Verify both app builds and tests; update both platform feature matrices and release notes together.

## Security and data boundaries

This is a unified Collective Vision product decision, not permission to expose credentials, private app storage, camera feeds, health/biometric information, financial data, or personal data between devices. Only explicitly authorized, purpose-limited messages may cross the Hive gateway. Do not commit secrets, private keys, tokens, or production data. The admin client cannot silently approve its own untrusted enrollment or disable server-side authorization.

## Current implementation status

This document records the approved target architecture (updated December 12, 2026). It does not claim that the Android phone is already enrolled as admin or that either app is fully connected. Role-based UI gating and backend provisioning remain to be applied. The Android app includes its native Meta Wearables integration and local inventory foundation. The iOS app includes local inventory, approvals, and Meta DAT registration/discovery. The Hive service is an authenticated staging implementation; production node provisioning and durable storage remain separate deployment gates.

## Completion criteria

- Android device enrolled and backend-verified as the Primary/Admin node.
- iOS enrolled with a distinct Secondary / Client node identity.
- Authenticated two-way message exchange succeeds.
- Heartbeats, delivery acknowledgements, offline queue/retry, revocation, and audit behavior pass tests.
- Shared features have matching iOS/Android behavior and test coverage; admin surfaces appear only on the authorized Admin device.
- No claim of production readiness until key management, operator authentication, and deployment configuration pass security review.
