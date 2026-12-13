-- Proposal check: every function in schema inventory has a pinned search_path.
--
-- PROPOSAL VERIFICATION ONLY. Not part of inventory_service/tests/run_tests.sh
-- (that script runs tests/test_*.sql only, and it does not descend into
-- tests/proposed/). Do not rename this file to tests/test_*.sql. CI would
-- then run it without the proposed migration, and the five helpers from
-- 0001 and 0002 would fail this check.
--
-- Do not point this at a live or remote database. Throwaway Postgres only.
-- The Supabase shim is a local stand-in. Never apply the shim, or this
-- file, to a hosted Supabase project.
--
-- From the repository root, against an EMPTY local database:
--
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/supabase_shim.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/0001_tenant_core.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/0002_count_drafts.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/helpers.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/proposed/0004_function_search_path.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/proposed/function_search_path_pinned.sql
--
-- Draft PR #99's proposed/0003 may also be loaded. Its function already
-- pins search_path. This script requires the 18 functions from 0001 and
-- 0002, and it requires every function in inventory — including any added
-- later — to have some search_path setting. It does not require 0003.

\set ON_ERROR_STOP on
\set QUIET on
set client_min_messages = notice;
\o /dev/null

-- Fail first with the signatures that have no search_path setting, so a
-- run without proposed 0004 names chain_audit, current_user_id,
-- init_count_session, is_member, and reject_change instead of a bare count.
do $$
declare
  missing text;
begin
  select string_agg(
           format('%I.%I(%s)', n.nspname, p.proname, pg_get_function_identity_arguments(p.oid)),
           ', ' order by p.proname)
    into missing
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'inventory'
    and p.prokind = 'f'
    and not exists (
      select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) cfg
      where cfg like 'search_path=%'
    );
  if missing is not null then
    raise exception 'inventory functions with no search_path pin: %', missing;
  end if;
end $$;

-- The 18 functions created by 0001 and 0002. Each must exist and must
-- carry search_path=inventory, pg_temp (the list 0001/0002 already use,
-- and the list 0004 applies to the five that were missing it).
select t.ok(
  (
    select count(*) = 18
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'inventory'
      and p.prokind = 'f'
      and p.proname in (
        'reject_change', 'init_stock', 'init_policy', 'chain_audit', 'current_user_id',
        'has_role', 'is_member', 'needs_approval', 'write_audit', 'require_member',
        '_apply_movement', 'confirm_change', 'decide_approval', 'reverse_movement',
        'init_count_line', 'init_count_session', 'submit_count', 'cancel_count'
      )
      and exists (
        select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) cfg
        where cfg ~ '^search_path=inventory,[[:space:]]*pg_temp$'
      )
  ),
  'all 18 inventory functions from 0001 and 0002 pin search_path to inventory, pg_temp'
);

-- No function in the schema may omit the setting. Covers the 18 above and
-- any later function (for example count_assist_tenant from proposed 0003).
select t.ok(
  (
    select count(*) = 0
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'inventory'
      and p.prokind = 'f'
      and not exists (
        select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) cfg
        where cfg like 'search_path=%'
      )
  ),
  'every function in schema inventory has a pinned search_path'
);

-- The five helpers named on issue #70 stay invoker-rights. 0004 only
-- pins search_path. It must not turn them into SECURITY DEFINER.
select t.ok(
  (
    select count(*) = 5 and bool_and(not p.prosecdef)
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'inventory'
      and p.prokind = 'f'
      and (
        (p.proname = 'reject_change' and p.pronargs = 0)
        or (p.proname = 'chain_audit' and p.pronargs = 0)
        or (p.proname = 'current_user_id' and p.pronargs = 0)
        or (p.proname = 'is_member' and p.pronargs = 1)
        or (p.proname = 'init_count_session' and p.pronargs = 0)
      )
  ),
  'the five follow-up helpers stay invoker-rights'
);

-- confirm_change, decide_approval, and submit_count were already pinned
-- in 0001 and 0002. They stay SECURITY DEFINER.
select t.ok(
  (
    select count(*) = 3 and bool_and(p.prosecdef)
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'inventory'
      and p.prokind = 'f'
      and p.proname in ('confirm_change', 'decide_approval', 'submit_count')
  ),
  'confirm_change, decide_approval, and submit_count stay security definer'
);

-- current_user_id is not exercised by test_01 or test_02. Its body is
-- `select auth.uid()`, which is schema-qualified, so pinning search_path
-- must not change the value.
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c1"}', false);
select t.ok(
  inventory.current_user_id() = '00000000-0000-0000-0000-0000000000c1'::uuid,
  'current_user_id still returns the session subject after search_path is pinned'
);
select set_config('request.jwt.claims', '', false);
select t.ok(
  inventory.current_user_id() is null,
  'current_user_id is null when the session has no subject'
);

\o
\echo 'ALL SEARCH_PATH PIN CHECKS PASSED'
