# D-INV-03 — Initial inventory approval policy

**Decision date:** December 9, 2026  
**Status:** Approved — policy decision  
**Approving authority:** Explicit approval from a project co-authority in the December 9, 2026 conversation, under `docs/governance_and_operations.md`, Rules 1 and 7.  
**Scope:** Initial Collective Vision inventory pilot policy. This is a project policy decision, not a legal or financial commitment.

## Decision

The initial inventory approval policy is:

1. **Routine changes:** Any authenticated staff member may submit routine inventory changes.
2. **AI-assisted counts:** Every AI-generated count must be reviewed and confirmed by a named, authenticated human, regardless of the size of the proposed change. AI output alone must never create or modify an official inventory record.
3. **Manager threshold:** A change requires manager approval when either threshold is met: an absolute change of at least 10 units **or** a variance of at least 20% from the current on-hand quantity. Meeting either threshold is sufficient; both are not required.
4. **Reversals:** Only a manager or owner may reverse a recorded inventory movement. A reversal is a new, auditable movement with the opposite effect; the original movement remains in history.
5. **Two-person rule:** When a business enables the two-person rule, the submitter of a significant change cannot approve that same change. The approver must be a different authorized manager.

## Rationale

This policy preserves human responsibility for AI-assisted counts, adds management review for material stock changes, limits reversal authority, and supports stronger separation of duties where a business enables the two-person rule.

## Required enforcement

- Enforce authenticated staff and manager/owner roles on the server for online authoritative operations; a client-entered name or local PIN label is not proof of an organization role.
- Enforce threshold evaluation and approval atomically with the stock-version check on the server.
- Keep audit history append-only and record the submitter, approver, reason, quantities/delta, decision method, and timestamps.
- Do not let AI/service identities create approved stock records.
- Keep offline PIN decisions explicitly labelled `offlinePIN`; do not silently treat them as online manager approvals. When synchronization is implemented, offline decisions require online review/reconciliation before they become authoritative server records.
- Preserve idempotency and stale-stock rejection so retries or concurrent changes cannot double-count or approve against an outdated quantity.

## Implementation boundary and unresolved dependencies

This decision approves the policy only. It does **not** claim that online sign-in, organization role administration, the tenant backend, cross-device approval queues, or production hosting are deployed.

The repository currently documents device-local inventory storage and device-local PIN enrollment, and the proposed `inventory_service` is not deployed. The online identity provider, backend hosting/ownership, tenant/role administration, and offline reconciliation policy remain implementation dependencies. Until those are delivered and tested, the apps must not represent a local PIN label as a verified company manager role or claim that cross-device approvals are live.

The initial threshold policy is decided; infrastructure and rollout decisions remain tracked separately under INV-01 and the relevant authentication/deployment work.

## Source records preserved

- `docs/manager-approval-auth-contract.md` — existing mobile and proposed online approval contract.
- `inventory_service/README.md` — proposed tenant-core behavior and previously documented policy assumptions.
- `docs/research/inventory/INVENTORY_BUILD_PLAN.md` — original plan and conflict notes, preserved with this decision linked as a dated addendum.
- `docs/OPEN_QUESTIONS_AND_DECISIONS.md` — decision register entry dated December 9, 2026.

This decision supersedes conflicting *proposed policy assumptions* only to the extent stated above. It does not silently rewrite or erase historical source documents.
