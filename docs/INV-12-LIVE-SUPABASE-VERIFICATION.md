# Issue #70 / INV-12 — Live Supabase Verification Checklist

**Status:** Provisioning confirmed. Migration deployment and live RLS behavior still require verification.

This checklist does not claim the live project is verified. It records exactly what must still be confirmed before inventory is treated as live across devices.

## 1. Migrations applied

Run `inventory_service/migrations/0001_tenant_core.sql` and `0002_count_drafts.sql` against the provisioned Supabase project if they have not already been applied.

Then run:

```bash
psql "$DATABASE_URL" -f inventory_service/verification/verify_live_rls.sql
```

or paste the script into the Supabase SQL editor.

**Pass criteria**
- All ten tenant tables exist in the `inventory` schema.
- `relforcerowsecurity = true` on every one of them.
- Policies exist that key on membership / `auth.uid()`.
- Security functions (`require_member`, `has_role`, `write_audit`, etc.) exist.
- Append-only triggers exist on `inventory_movements` and `audit_log`.
- No direct INSERT/UPDATE/DELETE grants for `authenticated`, `anon`, or `service_role` on those two tables.

## 2. Tenant isolation (manual)

With two test users belonging to different tenants:

- User A cannot SELECT or mutate any row belonging to tenant B, even when the request supplies tenant B’s ID.
- A forged client-side tenant ID is rejected by the database functions.

## 3. Session handling

- Access tokens are short-lived and refreshed through the official Supabase client flow.
- No password or long-lived provider credential is stored in plain app storage.
- Logout clears the session on both platforms.

## 4. Manager actions

- Manager approval is authorized by the database role, not by a locally entered name or offline PIN.
- Offline PIN remains explicitly marked `offlinePIN` and does not grant online manager rights.

## 5. Configuration

- Only the public anon/publishable key is injected at build/runtime.
- No service-role key or database password ships in either app or in Git.

## Next action

A human with access to the Supabase project must run the verification script and the isolation tests above, then record the results (pass/fail + date) on Issue #70.

Until those results are recorded, shared inventory remains disabled and local inventory stays a cache/draft only.
