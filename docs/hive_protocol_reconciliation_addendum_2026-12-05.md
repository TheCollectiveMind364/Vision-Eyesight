# Hive Protocol Reconciliation and Staging Addendum — 2026-12-05

**Status:** Implementation proposal on the Hive reconciliation branch; not merged or deployed.
**Preservation:** The earlier simulator, protocol notes, adapter guide, and deployment notes remain in repository history. The legacy simulator remains available; the schema-conformant v1 gateway is additive.

## Contract reconciliation

The original schema uses `sender_node_id` and `recipient_node_id`, UUID message IDs, correlation IDs, policy revisions, and a payload SHA-256. The earlier local simulator used a different envelope shape (`sender`, `recipient`, and a free-form payload) and did not validate the normative schema. Those shapes must not be mixed.

The reconciliation branch adds `hive_gateway/protocol_v1.py`, which:
- Validates the normative JSON Schema with date-time/UUID format checks.
- Requires an Ed25519 signature over the canonical envelope excluding the signature field.
- Verifies the payload SHA-256, active sender and recipient, tenant equality, shared declared scope, expiry, policy revision, message size, and message-ID idempotency.
- Stores only synthetic simulator messages in SQLite and records local audit events.
- Opens no socket, exposes no API route, and is not a production network service.

The schema now explicitly includes the signature field required by the signing implementation. The older `hive_gateway/gateway.py` remains unchanged as a historical simulator; new v1 conformance work should use the additive protocol module.

## CI coverage

The Hive workflow now runs the schema tests, legacy simulator tests, v1 protocol tests, reliable-delivery tests, and health-only service tests as separate steps.

## Render setting discrepancy

The existing `render.yaml` sets `autoDeployTrigger: commit`, while the earlier staging guide says automatic deployment is disabled. This addendum records the discrepancy without changing Render settings. The actual dashboard configuration and intended deployment behavior require human verification. No deployment was triggered by this addendum.

## Security and deployment limits

This remains a local simulator plus a health-only Render shell. It does not implement operator-authenticated enrollment/approval endpoints, persistent production registry, production key custody or rotation, mTLS, signed remote acknowledgements, rate limiting at an internet ingress, PostgreSQL, monitoring, backup/recovery, or a production data-retention policy. Do not send real customer, health, biometric, financial, camera, or inventory data.

## Robbie workstream boundary

No files under `apps/collective-vision-ios/`, `apps/collective-vision-android/`, or Robbie's separate workstream were changed by this addendum. No source, credentials, or app-private data were transferred.
