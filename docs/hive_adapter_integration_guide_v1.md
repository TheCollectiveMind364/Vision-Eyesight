# Hive Adapter Integration Guide — v1

**Status:** Integration plan; no client adapter or live endpoint exists yet.
**Applies to:** Independently maintained Collective clients that are explicitly approved to join the Hive network.

## Boundary first

The Hive protocol is a separately versioned interface. Joining it does not require applications to share source code, local databases, release schedules, or credentials. This guide does not authorize changes to Robbie's separate iOS project (`apps/collective-vision-ios/`), and that directory is outside this workstream.

## Proposed adapter responsibilities

Each client owns a small adapter boundary with these responsibilities:
- Create a node registration request from app identity and declared capabilities.
- Receive registry-issued node identity and approved scopes; never self-approve.
- Convert app-owned domain events into v1 envelopes.
- Sign/authenticate outbound requests using platform-backed key storage.
- Persist only approved outbound events in the app's encrypted local queue.
- Process acknowledgements and update local sync status.
- Reject unknown protocol versions, scopes, and message types.
- Expose connection state as disconnected, connecting, connected, syncing, synchronized, or error.

The adapter must not expose an app's local database, manager PIN, authentication secrets, or unrelated user data to the network.

## Initial app mapping

| Independent client | Candidate node type | Initial scope | Explicit exclusions |
|---|---|---|---|
| Collective Vision Android in this repository | mobile_app | `vision.status`, later approved `inventory.event` | No remote camera activation, no remote inventory mutation |
| Independent Collective Vision iOS prototype under `apps/collective-vision-ios-chatgpt/` | mobile_app | `vision.status`, later approved `inventory.event` | No remote camera activation, no remote inventory mutation |
| Hive gateway (future) | gateway | Registry-approved routing and acknowledgements | No tenant-wide unrestricted data access |

These are proposed mappings, not active registrations or grants. Robbie's separate app is intentionally not listed as an integration target.

## Safe first exchange

The first end-to-end prototype should use synthetic node identities and synthetic status events only:

1. Local simulator creates two test nodes.
2. Registry stub approves both with test-only scopes.
3. Node A sends a non-sensitive `event` envelope to Node B.
4. Gateway validates schema, node status, scope, expiry, policy revision, and payload hash.
5. Gateway stores the message once and returns `received`.
6. A test consumer marks it `processed` and returns a separate processing acknowledgement.
7. Re-send the same message ID and verify no duplicate event is created.
8. Revoke Node A and verify subsequent submissions are rejected.

## Domain-event policy

For inventory, the first shared events should be informational records such as `inventory.count.recorded` or `inventory.movement.recorded`, carrying source record IDs and provenance. The Hive must not become an alternate authority for on-hand quantity. Each inventory application remains authoritative for its local records and its own approval queue. A future cross-device inventory workflow needs a separately reviewed ownership, conflict, and manager-approval contract before any writes are enabled.

For Vision, status events may report user-initiated session state and coarse health metadata. Camera frames, audio, images, or biometric-derived data are excluded from the initial protocol pilot.

## Conformance checklist

- [ ] JSON Schema validation for registration and message envelopes.
- [ ] Authenticated transport and server-side authorization.
- [ ] Registry enrollment, rotation, and revocation.
- [ ] Tenant isolation and least-privilege scopes.
- [ ] Message expiry, replay protection, and idempotent ingestion.
- [ ] Separate received vs processed acknowledgements.
- [ ] Durable bounded queue and recovery after restart.
- [ ] Audit trail and explicit error states.
- [ ] No remote execution or silent business-data mutation.
- [ ] Independent security review before real user or business data.

## Decisions still required

A production implementation still needs an approved hosting location, identity provider/key lifecycle, database and queue technology, tenant model, retention schedule, incident response ownership, and a jointly reviewed pilot scope. Keep provider credentials out of source control and out of mobile binaries.
