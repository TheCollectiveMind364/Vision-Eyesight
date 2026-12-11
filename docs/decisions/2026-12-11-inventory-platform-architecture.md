# Inventory platform architecture decision

**Decision ID:** D-INV-01A  
**Date:** December 11, 2026  
**Status:** Approved for architecture and implementation planning  
**Approving human:** James Robert Berry (explicit approval in the December 11, 2026 project conversation)  
**Scope:** Collective Vision inventory platform only

## Decision

The Collective Vision inventory system will use:

1. **Supabase Auth** for online user authentication and session identity.
2. **Supabase Postgres** as the authoritative inventory database, using the existing `inventory_service/migrations/` schema, database functions, and forced row-level security.
3. **Render** for the existing Hive gateway and signed inter-node messaging. Hive remains an event/coordination layer, not the inventory system of record.
4. **Native iOS and Android clients** that authenticate through Supabase Auth and use the authenticated subject (`auth.uid()`) for tenant membership and role checks.

The existing device-local inventory stores remain useful for offline cache/drafts during migration, but they are not authoritative shared stock and must not silently overwrite server state.

## Security requirements

- Database row-level security and database grants/functions are the tenant security boundary; UI filtering is not sufficient.
- Client-supplied tenant IDs are never trusted without a server-side membership check.
- No Supabase service-role key, database password, signing private key, or other privileged credential may ship in either mobile app.
- Public client configuration (project URL and anon/publishable key) is supplied through build/runtime configuration, not committed as a real project credential.
- Every inventory movement continues to require a server-authenticated human confirmation; manager thresholds and reversals follow D-INV-03.
- Offline PIN remains explicitly local and marked `offlinePIN`; it does not prove an online company identity or manager role.

## Explicitly not approved by this decision

This is an architecture decision, not permission to create accounts, incur charges, upgrade plans, provision production resources, or deploy a live service.

Still requiring separate operational setup/approval:
- Create or select the Supabase project and decide its account owner.
- Confirm plan/billing before any paid resource is enabled.
- Supply the project URL and public client key through secure app configuration.
- Configure authorized tenant membership and initial manager/owner assignments.
- Decide offline reconciliation behavior before offline drafts can become authoritative online records.
- Complete backups, restore testing, monitoring, and production rollout checks.

No credentials or real business/customer data belong in GitHub issues, PRs, or source files.

## Existing foundation reviewed

- `inventory_service/migrations/0001_tenant_core.sql`: tenant schema, forced RLS, role checks, approval functions, append-only stock movements and audit records.
- `inventory_service/migrations/0002_count_drafts.sql`: human-reviewed daily count drafts.
- `inventory_service/tests/`: synthetic-data database tests.
- `.github/workflows/inventory-service.yml`: automated Postgres migration/isolation test workflow.
- `docs/manager-approval-auth-contract.md`: online identity and offline PIN boundary.
- `docs/decisions/2026-12-09-inventory-approval-policy.md`: approved D-INV-03 policy.

The inventory-service workflow on main commit `860b3410495b2ab0e5179aa07c60288b2e1c905f` completed successfully. That proves the repository's synthetic Postgres test suite passed; it does not prove deployment to Supabase or live multi-device operation.

## Next implementation

Issue #70 tracks INV-12: native Supabase Auth sign-in/session handling, tenant membership resolution, business selection, secure session persistence, and authenticated calls from both apps. The live project configuration and operational setup remain gated as described above.

## Preservation

Earlier proposals and open-question entries are retained as historical records. This decision supersedes only the platform-selection uncertainty for the inventory system; it does not resolve unrelated ownership, pricing, pilot, model-vendor, privacy-retention, or legal questions.
