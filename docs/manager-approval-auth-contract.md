# Management approval and identity contract

## Implemented in the unified Collective Vision mobile applications

- Significant stock changes are held as pending requests; official on-hand quantity does not change until approval.
- The threshold is configurable and triggers when either the absolute unit delta OR percentage variance is met. Initial defaults are 10 units OR 20%.

> Note (2026-12-07, Ember/Grok): Under `docs/research/inventory/INVENTORY_BUILD_PLAN.md`, any AI-suggested count always needs a signed-in human to confirm, whatever its size. The manager threshold (over 10 units or 20%) is an extra layer on top of that.
- Routine changes below both thresholds continue through normal review and confirmation.
- A manager decision requires a reason and is recorded with request, submitter, manager identifier, decision method, quantities, and timestamp.
- Approval is rejected if the product quantity changed after the request was submitted.
- Android stores a salted PBKDF2 verifier encrypted by an Android Keystore AES-GCM key. iOS stores a salted PBKDF2 verifier in Keychain with this-device-only accessibility. Both apply a temporary lockout after repeated failures.
- Offline PIN decisions are local to the device. They do not synchronize between phones and are not organization-wide account authentication.

## Identity boundary — do not overstate local PIN

The manager identifier entered during local PIN enrollment is a locally supplied label. A successful PIN proves knowledge of the PIN enrolled on that device; it does not independently prove an employee's company role. Initial enrollment must be performed by an authorized manager on a trusted device. Do not expose a self-service reset path. Lost-PIN recovery must use an authenticated administrator process.

## Approved online account identity and approval architecture

The approved identity provider is Supabase Auth, with Supabase Postgres as the inventory system of record. The project is provisioned; mobile authentication and live database integration remain implementation work. The client must never collect or store an organization's account password or long-lived provider token.

Proposed server contract:

- POST /v1/inventory/approval-requests — authenticated employee submits an immutable request.
- GET /v1/inventory/approval-requests?status=pending — list pending requests for the authenticated tenant.
- POST /v1/inventory/approval-requests/{requestId}/decision — manager submits approve/reject, reason, and idempotency key.
- Server verifies the authenticated subject has the manager role for the same tenant, checks the stock version is still current, and commits the decision and inventory movement atomically.
- Every decision is append-only and server-timestamped. Clients display server decision status and never infer approval from a client-side name.
- Offline PIN decisions remain explicitly marked offlinePIN; when synchronization is added, conflicts must be reviewed rather than silently overwritten.

## Remaining implementation gates before online account authentication

1. Verify the `inventory` schema, both migrations, functions, grants, and FORCE RLS policies are applied to the provisioned Supabase project.
2. Configure the project URL and public anon/publishable key in each app's secure build/runtime configuration. The URL is public; the anon key is intended for client use only with correctly enforced RLS. Never ship a service-role key or database password.
3. Implement tenant membership onboarding and server-side manager-role administration; clients must not be able to grant themselves roles.
4. Decide whether offline PIN approvals may later synchronize, and what reconciliation policy applies.

No credentials, secrets, or production service endpoints belong in this repository.

## Approved policy addendum — December 9, 2026

The initial inventory approval policy is approved and recorded in `docs/decisions/2026-12-09-inventory-approval-policy.md`. In summary: routine changes may be submitted by authenticated staff; every AI-generated count requires named human confirmation; manager approval is required at 10 units OR 20% variance; only managers/owners may reverse movements; and the two-person rule, when enabled, requires a different manager to approve a submitter's significant change.

This policy approval does not deploy the proposed online service or authenticate company roles in the current device-local PIN flow. A local PIN label remains device-local and must not be represented as a server-verified manager identity. Offline PIN decisions remain explicitly marked `offlinePIN` and require online review/reconciliation before becoming authoritative server records. Hosting and identity-provider decisions remain open.


## Platform decision addendum — December 11, 2026 (D-INV-01A)

Supabase Auth is selected for online identity and Supabase Postgres for authoritative inventory storage. Render remains the Hive gateway. This resolves the identity-provider and database architecture choice; it does not mean online authentication is implemented or deployed.

The Supabase project is provisioned; its dashboard reference is documented in `docs/supabase_project.md`. Issue #70 tracks the remaining app integration: verify the deployed schema/policies, supply the public project URL and anon/publishable key through secure configuration, implement native sign-in/session refresh and secure persistence on both platforms, resolve memberships/roles from the database, and call only the existing tenant-scoped database functions. No service-role key or database password may be included in a mobile app. Offline PIN remains a local fallback marked `offlinePIN`, not a verified organization role. The offline reconciliation policy remains open.
