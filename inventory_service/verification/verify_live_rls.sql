-- Collective Vision — live Supabase verification script for Issue #70 / INV-12
-- Run this against the provisioned Supabase project as a superuser or the postgres role
-- AFTER the inventory_service migrations have been applied.
-- It does not modify data. It only reports whether the required protections exist.
--
-- Usage (example):
--   psql "$DATABASE_URL" -f inventory_service/verification/verify_live_rls.sql
-- or paste into the Supabase SQL editor.

\echo '=== 1. Schema and tables exist ==='
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'inventory'
  AND table_name IN (
    'tenants','memberships','approval_policies','locations','products',
    'stock_levels','suggestions','approval_requests','inventory_movements','audit_log'
  )
ORDER BY table_name;

\echo '=== 2. FORCE ROW LEVEL SECURITY is on ==='
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'inventory'
  AND c.relkind = 'r'
  AND c.relname IN (
    'tenants','memberships','approval_policies','locations','products',
    'stock_levels','suggestions','approval_requests','inventory_movements','audit_log'
  )
ORDER BY c.relname;

\echo '=== 3. Policies exist on tenant tables ==='
SELECT schemaname, tablename, policyname, permissive, roles, cmd
FROM pg_policies
WHERE schemaname = 'inventory'
ORDER BY tablename, policyname;

\echo '=== 4. Key security functions exist ==='
SELECT routine_name, security_type
FROM information_schema.routines
WHERE routine_schema = 'inventory'
  AND routine_name IN (
    'current_user_id','has_role','require_member','write_audit',
    'approve_count','_apply_movement','needs_approval'
  )
ORDER BY routine_name;

\echo '=== 5. Append-only protections on movements and audit ==='
SELECT tgname, tgrelid::regclass AS table_name
FROM pg_trigger
WHERE tgrelid IN (
  'inventory.inventory_movements'::regclass,
  'inventory.audit_log'::regclass
)
AND NOT tgisinternal
ORDER BY table_name, tgname;

\echo '=== 6. Grants: service_role and authenticated should not have direct writes on movements ==='
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'inventory'
  AND table_name IN ('inventory_movements','audit_log')
  AND grantee IN ('authenticated','anon','service_role')
ORDER BY table_name, grantee, privilege_type;

\echo '=== Verification complete. Review output above. ==='
\echo 'Expected: all listed tables exist, rls_forced = true, policies present,'
\echo 'security functions present, append-only triggers present, and no direct'
\echo 'INSERT/UPDATE/DELETE grants for authenticated/anon/service_role on movements or audit_log.'
