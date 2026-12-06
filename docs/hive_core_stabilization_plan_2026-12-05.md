# Collective Hive Core Stabilization Plan — 2026-12-05

**Status:** Owner-approved implementation roadmap; staged implementation and verification remain in progress.
**Direction:** The Collective Vision iPhone and Android clients are part of one unified Collective system. The designated iOS device is the primary/admin node; the Android device is the secondary node. This is an application role assignment, not proof that either physical device is enrolled or connected.
**Independent review:** Independent review is optional and may be requested by the owner at selected milestones.

## 1. Approval and scope

The project owner approved implementation of the remediation findings supplied from Grok's repository audit. Work is authorized across the Hive backend, persistence, delivery lifecycle, node administration, and both mobile clients. Implementation must remain reviewable, tested, and reversible. No secrets, signing keys, private keys, or bearer tokens may be committed or pasted into chat.

This plan is additive. It does not delete or silently rewrite earlier architecture notes. Where historical documents describe separate workstreams, this plan records the newer owner-approved unified direction while preserving the original documents and provenance.

## 2. Verified baseline at planning time

The reviewed `main` baseline is commit `3847d301a27a00df61b0d994c5796452cda49a6f`.

- `hive_gateway/protocol_v1.py` is the schema-conformant v1 implementation used by `hive_gateway/service.py`.
- `hive_gateway/gateway.py` is a legacy local simulator with a different envelope shape. It remains in the repository and must not be mixed into the v1 HTTP path.
- `hive_gateway/delivery.py` is a SQLite outbox/retry component using the legacy `recipient` field. It is not integrated into the v1 HTTP delivery/ack lifecycle.
- The HTTP service uses `/tmp/hive-staging.sqlite3` by default. Render's current blueprint is free-plan and does not define PostgreSQL or a persistent disk.
- The v1 service exposes message submission, inbox retrieval, heartbeat, and primary-admin node listing. It does not yet expose a complete signed acknowledgement lifecycle or durable enrollment/approval workflow.
- Android and iOS have authenticated heartbeat foundations, but neither client yet implements the complete signed send/pull/ack/offline-queue lifecycle.
- Existing CI build/test success is not evidence of real-device connectivity.

These are repository observations, not a claim that the live Render service or either physical device is currently connected.

## 3. Implementation workstreams and acceptance gates

### A. Canonical protocol and legacy compatibility

1. Make the v1 envelope fields `sender_node_id` and `recipient_node_id` the only contract for new network traffic.
2. Add an explicit compatibility adapter or deprecation boundary for the old `sender`/`recipient` simulator and outbox shape.
3. Migrate tests and callers deliberately; do not silently reinterpret old persisted rows.
4. Preserve the old simulator and its tests until a reviewed migration proves it can be retired safely.

**Acceptance:** no v1 network path accepts the legacy envelope; tests cover both the v1 contract and any explicit compatibility adapter; no existing records are discarded.

### B. Durable persistence and PostgreSQL

1. Introduce a repository/storage interface for message, inbox, idempotency, audit, registry, and delivery state.
2. Keep SQLite as the fast local test adapter.
3. Add PostgreSQL implementation and pinned driver dependency, schema migrations, indexes, transaction boundaries, and concurrency tests.
4. Use a dedicated database URL supplied through Render secret configuration; never store credentials in YAML or Git.
5. Validate backup/restore and restart persistence before directing real-device traffic to PostgreSQL.

**Acceptance:** integration tests pass against PostgreSQL; duplicate/replay behavior remains atomic under concurrent requests; a restart test proves persisted messages, acknowledgements, registry state, and audit rows survive.

**Cost boundary:** keep the existing Render free service for now. Do not create or upgrade to a paid resource without a separate explicit owner decision. Until an affordable durable database is provisioned, staging remains synthetic/disposable and is not represented as durable.

### C. Complete server delivery lifecycle

Implement explicit states and authenticated routes for:
- signed message submission and durable receipt;
- recipient inbox pull with bounded pagination;
- signed application-level acknowledgement, distinguishing received from processed/rejected;
- idempotent acknowledgement and duplicate handling;
- retry scheduling, leases, expiry, and dead-letter inspection/replay;
- durable audit events for all state transitions.

The transport must not equate HTTP success with business processing. Human approval remains required for consequential inventory or administrative actions.

**Acceptance:** tests cover duplicate send, duplicate ack, invalid signatures, replay, expiry, revoked nodes, tenant isolation, retry/backoff, lease recovery, dead letters, and delivery-vs-processing semantics.

### D. Primary Admin and node enrollment

1. Implement a pending enrollment request bound to a node public key and tenant.
2. Require an authenticated primary-admin decision to approve or reject; clients cannot self-assign roles.
3. Persist approvals, revocations, key fingerprints, role changes, and actor/time/reason audit details.
4. Enforce one designated primary-admin identity per tenant unless a future documented policy explicitly allows more.
5. Support safe key/token rotation and revocation without exposing secrets.

The intended initial assignment is iOS device = `primary_admin`, Android device = `secondary`. This assignment is configuration intent only until both devices complete secure enrollment and verified heartbeats.

**Acceptance:** tests prove secondary nodes cannot approve/revoke, revoked nodes cannot authenticate, role changes are audited, and a primary-admin recovery path exists.

### E. iOS and Android parity

Implement matching protocol behavior on both clients:
- secure per-device credential storage;
- Ed25519 signing and verification using vetted platform cryptography;
- canonical v1 envelope creation and validation;
- send, pull-pending, signed acknowledgement, and bounded encrypted offline queue;
- retry and expiry handling;
- clear connection, pending, delivered, processed, and error states;
- no private key or bearer token logging.

Keep platform-native secure storage: iOS Keychain and Android Keystore. Maintain feature parity through shared protocol fixtures and cross-platform contract tests.

**Acceptance:** identical fixture vectors pass on both platforms; each client passes send/pull/ack/retry tests; CI builds both; physical-device tests are recorded separately from CI.

### F. Two-node and business-payload pilot

1. Add synthetic two-node integration tests before any live device traffic.
2. Verify both directions, duplicate handling, offline recovery, restart persistence, revocation, and admin authorization.
3. Start the first business payload with a low-risk inventory observation/proposal only; do not permit automatic stock mutation.
4. Require a human to confirm product, location, quantity operation, and resulting inventory change.
5. Record the audit trail and rollback/correction path.

**Acceptance:** synthetic two-node tests pass; then both physical devices complete authenticated enrollment, heartbeat, send, pull, and signed ack; finally, a human-approved synthetic or low-risk pilot is completed. No device connection is claimed before evidence exists.

## 4. Current implementation progress

- **Completed in PR #37:** canonical outbox routing with an explicit legacy compatibility adapter; signed recipient acknowledgement verification and persistence; acknowledgement idempotency and recipient authorization; authenticated HTTP acknowledgement endpoint; defensive acknowledgement-field validation.
- **Completed in PR #37:** the database layer now supports SQLite and PostgreSQL connections, PostgreSQL advisory locking for idempotent delivery/acknowledgement transactions, and a runtime `HIVE_DATABASE_URL` setting.
- **Completed in PR #37:** an additive, versioned initial schema migration now creates the node registry, messages, acknowledgements, audit log, and migration ledger without dropping existing tables or data; SQLite tests verify repeatable application. The PostgreSQL driver is pinned and an ephemeral PostgreSQL service is included in CI integration tests; this does not provision or connect a production database.
- **Completed in PR #37:** message receipt and acknowledgement writes now use atomic SQLite transactions; regression coverage exercises concurrent duplicate delivery and concurrent duplicate acknowledgements across separate database connections. The registry also has an optional SQLite persistence adapter for node identity, approval, revocation, and heartbeat state, with restart coverage.
- **Completed in PR #37:** iOS and Android now generate Ed25519 signing identities, keep private key material in platform-protected storage, sign recipient acknowledgements, and expose message processed/rejected actions.
- **Completed in PR #37:** Android release builds now support a persistent owner-managed keystore, a conditional signed-release CI artifact, and versionCode 2.
- **Completed in PR #37:** iOS and Android now create signed v1 outbound event envelopes, calculate the same canonical payload SHA-256 digest, and submit through the authenticated `POST /v1/messages` endpoint. Both mobile clients include a text-message composer; cross-platform payload-hash fixtures lock the serialization contract.
- **Completed in PR #37:** transient mobile send failures are saved in encrypted local outboxes (Android AES-GCM with Android Keystore; iOS Keychain), shown as pending rather than delivered, and retried after the next successful heartbeat. Queue entries are removed only after the server accepts the message; explicit credential reset also clears unsent local entries.
- **Completed in PR #37:** mobile credential writes now require durable persistence; incomplete Android encrypted records fail closed; iOS Keychain updates no longer delete existing credentials before replacement, and reset reports completion only after protected outbox, credential, and signing-key deletion succeeds.
- **Completed in PR #37:** the primary-admin API can approve or revoke owner-provisioned pending secondary nodes in the same tenant. `approval_required: true` keeps a configured node pending until primary-admin approval; secondary nodes cannot approve/revoke, and the primary admin cannot revoke itself. The iOS primary-admin screen exposes Approve and confirmed Revoke actions; the primary admin itself must be bootstrapped active out-of-band. The keystore itself is intentionally not in Git; owner-managed GitHub Actions secrets are required before a signed release can be produced. A shared signing fixture is verified by Python, Swift, and Kotlin tests. The displayed public key must still be provisioned into the trusted server registry before acknowledgements can succeed.
- **Completed in PR #37:** node registration, approval, and revocation now write durable lifecycle audit events; approval/revocation events identify the authenticated primary-admin actor and affected node fingerprint.
- **Completed in PR #37:** inbox retrieval is bounded (1–100 messages per request) and cursor-paginated; both mobile clients accept a page size and continuation cursor, display received messages, and expose a load-more action. iOS and Android have inbox response decoding/parsing tests.
- **Earlier verification:** protocol-contract CI passed on earlier atomic-delivery and server-pagination commits. Those results do not verify the current PR head.
- **Current verification status:** the latest Android, iOS, and Hive workflow attempts for the current PR head failed before executing their first step; job records show no executed steps or runner assignment. This is an Actions runner/startup blocker, not a reported compiler or test failure. The current changes remain unverified by CI.
- **Still outstanding:** authenticated self-service enrollment requests and safe one-time credential issuance; backup/restore and production restart validation; server-side dispatch leases and retry coordination for multiple workers; real-device pilot. Production PostgreSQL provisioning, trusted public-key provisioning, and persistent Android release-keystore setup remain owner-controlled steps. Do not uninstall an existing Android installation until its data is backed up and the signing migration is planned.

## 5. Verification checkpoints

At each checkpoint, publish:
- commit and PR links;
- files changed and compatibility impact;
- automated test results and CI run links;
- security/privacy review notes;
- rollback plan;
- open questions and evidence still needed.

When the owner requests an independent review, findings should identify the exact commit/PR, severity, and required changes. The owner retains final authority over deployments, credentials, spending, and consequential data operations.

## 6. Rollback and preservation

- Keep all work on review branches; do not commit directly to `main`.
- Do not delete legacy gateway code, old database files, or existing mobile data as part of this roadmap.
- Use additive schema migrations and documented rollback steps.
- Back up persistent data before migrations and verify restoration.
- Keep the current staging service on synthetic data until durable storage and security gates pass.
- Never expose private keys, signing secrets, bearer tokens, database URLs, or customer data in Git, logs, screenshots, or chat.

## 7. Explicitly not claimed

This plan does not mean PostgreSQL has been provisioned, Render has been changed, credentials have been installed, either physical phone is enrolled, or messages are flowing between devices. Those outcomes require their own verified steps and evidence.
