# Management approval and identity contract

## Current local workflow

- Significant stock changes are held as pending requests; official on-hand quantity does not change until approval.
- The approval policy is configurable and triggers when either the absolute unit delta OR percentage variance is met. Initial defaults are 10 units OR 20%.
- Routine changes below both thresholds apply after normal review and confirmation.
- Every local decision requires a reason and records the request, submitter label, manager identifier, method, quantities, and timestamp.
- Approval is blocked if stock changed after submission.
- The offline manager PIN verifier uses PBKDF2 and is stored in Keychain with this-device-only accessibility. Repeated failures trigger a temporary lockout.
- Offline PIN decisions are device-local; they do not sync between phones and do not prove an employee's organization role.

## Identity boundary

The manager identifier entered during local PIN enrollment is a locally supplied label. A successful PIN proves knowledge of the PIN enrolled on this device; it does not independently prove company role. Initial enrollment must be performed by an authorized manager on a trusted device. There is no local reset path. Lost-PIN recovery requires authenticated administrator verification.

## Online account approval — not yet enabled

Online account approval is intentionally not implemented until the organization chooses an identity provider and approves a backend deployment. The app must never collect or store organization account passwords or long-lived provider tokens.

Proposed API:

- POST /v1/inventory/approval-requests — authenticated employee submits an immutable request.
- GET /v1/inventory/approval-requests?status=pending — list pending requests for the authenticated organization.
- POST /v1/inventory/approval-requests/{requestId}/decision — manager submits approve/reject, reason, and idempotency key.
- Server verifies the manager role and organization boundary, checks stock version, and atomically commits decision plus movement.
- Decisions are append-only and server-timestamped. Client-supplied manager names never count as authentication.
- Offline PIN decisions remain explicitly marked offlinePIN; sync conflicts require review, never silent overwrite.

## Approval needed before online account authentication

1. Identity provider (Microsoft Entra ID, Google Workspace, or existing company identity system).
2. Backend hosting and ownership.
3. Organization/tenant and manager-role administration model.
4. Whether offline PIN approvals may synchronize later and the reconciliation policy.

No credentials, secrets, or production endpoints belong in this repository.