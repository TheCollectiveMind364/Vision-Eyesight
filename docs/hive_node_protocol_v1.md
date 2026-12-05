# Hive Node Protocol v1 — Independent Integration Contract

**Status:** Versioned integration contract and schema foundation. Not a deployed service.
**Workstream:** The Collective Hive network, maintained independently from Robbie's separate application work.
**Base:** Existing Hive Brain and offline-sync architecture documents.

## 1. Purpose

Define one vendor-neutral envelope that independently developed Collective applications can use to identify themselves, exchange narrowly scoped events, acknowledge delivery, and later synchronize queued work.

The protocol is an integration boundary, not a shared app codebase. Each application remains independently buildable and releasable.

## 2. Explicit workstream boundary

This workstream may define and implement the shared Hive protocol, gateway, test harness, and adapters in its own directories. It must not edit, import, build against, or require Robbie's separate application project. In particular, `apps/collective-vision-ios/` is outside this workstream and remains untouched. The independent iOS prototype and Android application may adopt this contract through optional adapters after review.

No contributor should infer consent to transfer source code, credentials, customer data, or app-private data between workstreams from the existence of this protocol.

## 3. v1 node identity

A node is an application instance, service, or approved gateway—not a person. Each registration declares:
- Stable node ID and node type.
- Application/product identifier and version.
- Operator/tenant identifier assigned by the trusted registry.
- Public-key fingerprint or key reference (never a private key).
- Declared capabilities and requested scopes.
- Environment, registration status, and timestamps.

The registry must assign or validate identity. A client-supplied owner or tenant string is not proof of ownership. Registration is pending until an authorized registry approves it.

## 4. Message envelope

The JSON Schema files in `schemas/hive/` are normative for v1:
- `node-registration.schema.json`
- `message-envelope.schema.json`

Every message carries a unique ID, protocol version, sender and recipient node IDs, message type, creation/expiry timestamps, correlation ID, policy revision, requested scope, and content hash. The payload is type-limited and data-minimized.

v1 message types:
- `event`: factual observation or state-change record.
- `query`: request for permitted information.
- `ack`: delivery/processing status.
- `task_proposal`: advisory proposal requiring a separately authorized human decision.

There is deliberately no generic remote-execution or arbitrary shell/SQL command message in v1.

## 5. Delivery and trust rules

1. Authenticate the sending node using a registry-approved cryptographic identity.
2. Authorize sender, recipient, tenant, message type, and scope on every request.
3. Enforce expiry, policy revision, payload limits, and replay protection.
4. Verify integrity before processing; reject invalid or unknown schema versions.
5. Make event ingestion idempotent by message ID.
6. Return explicit states: `received`, `accepted`, `rejected`, `processed`, `failed`, or `expired`.
7. Use bounded retries with backoff; never treat transport delivery as business completion.
8. Record an audit event for registration, authorization, delivery, rejection, processing, and administrative changes.

Transport must use authenticated TLS. Production node authentication should use mutually authenticated TLS or an equivalent reviewed proof-of-possession scheme. Public-key enrollment, rotation, revocation, tenant assignment, and recovery require a trusted registry design before production.

## 6. Tenant and data isolation

Every production message must be authorized within a tenant/venue boundary. Cross-tenant routing is denied by default. A node receives only the minimum fields required for its declared purpose. Sensitive health, biometric, financial, employment, personal, and camera-derived data require a separate approved classification, purpose, retention, and access policy.

Do not put access tokens, passwords, private keys, raw payment data, or unnecessary raw camera/audio content in the envelope. Use encrypted object references with separate authorization for larger payloads.

## 7. Offline and synchronization behavior

Apps may retain approved local events in their own encrypted, bounded queues. On reconnection they re-authenticate, re-check current policy, and submit messages with their original unique IDs. The gateway acknowledges durable receipt; the client marks an item synchronized only after that acknowledgement. Duplicate submissions must not duplicate effects.

Conflicts, stale policies, revoked identities, and expired events are explicit outcomes requiring reconciliation or human review. No silent last-write-wins behavior for official inventory, approvals, or other consequential records.

## 8. Human approval boundary

The Hive may route observations and proposals. It must not bypass app-level authorization, inventory approval thresholds, manager decisions, safety controls, or legal requirements. A `task_proposal` is not an instruction to execute. Consequential actions require a separate, authenticated approval record and policy check at the system that owns the action.

## 9. Initial implementation sequence

1. Validate the JSON schemas with positive and negative fixtures.
2. Build an isolated local protocol simulator with synthetic nodes and synthetic data.
3. Implement a registry prototype with explicit node enrollment and revocation.
4. Add authenticated gateway ingress, authorization, idempotency, and audit.
5. Add a durable queue and explicit acknowledgements.
6. Test replay, expired messages, cross-tenant access, revoked keys, duplicate delivery, outage, and recovery.
7. Add optional Android and independent iOS adapters without changing Robbie's project.
8. Only after security review and human approval, select hosting and conduct a limited pilot.

## 10. Not yet implemented or claimed

This commit supplies the contract and machine-readable schemas only. It does not create a live Brain, cloud database, broker, identity provider, always-on mesh, cross-device sync, production encryption/key management, or remote-control capability. No application is connected to a live Hive endpoint. Hosting/provider selection and production credentials remain intentionally undecided.

## 11. Acceptance criteria

v1 is ready for a prototype only when schema fixtures pass; unknown versions and scopes are rejected; duplicate IDs are idempotent; expired/replayed messages are rejected; cross-tenant access is denied; revoked nodes cannot send; acknowledgements distinguish receipt from processing; and audit records explain every state transition.
