-- PROPOSAL ONLY. NOT DEPLOYED. DO NOT APPLY TO A LIVE OR REMOTE DATABASE.
--
-- Requires named human approval before anyone applies it, including to a
-- hosted Supabase project. Record the approver's name and the date in a
-- decision record. This file is not that approval.
--
-- Place: inventory_service/migrations/proposed/
-- inventory_service/tests/run_tests.sh applies migrations/*.sql only
-- (non-recursive). Leaving this file in proposed/ keeps it out of that loop
-- and out of CI.
--
-- Number: 0004. Open draft PR #99 adds
-- proposed/0003_count_assist_tenant_scope.sql. That file is not on main.
-- 0004 is the next free number. This file does not depend on 0003 and does
-- not modify it.
--
-- Assumes 0001_tenant_core.sql and 0002_count_drafts.sql are already applied.
-- Does not edit those files. Does not replace function bodies.
--
-- Follows the note on issue #70 (comment of 2026-12-12): the hosted
-- advisor reported five function_search_path_mutable warnings for
-- chain_audit, current_user_id, reject_change, is_member, and
-- init_count_session, and asked for a small migration that pins search_path.
-- Those five are invoker-rights helpers. They were created with no
-- search_path setting. See docs/privacy/SEARCH_PATH_FOLLOWUP.md.
--
-- confirm_change, decide_approval, submit_count, and the other SECURITY
-- DEFINER functions in 0001 and 0002 already use
--   set search_path = inventory, pg_temp
-- This file gives the five helpers that same fixed list. It does not
-- rewrite them, and it does not rewrite the functions that are already pinned.
--
-- ALTER FUNCTION ... SET search_path changes only the function's
-- configuration. Owner, grants, volatility, language, and body stay as
-- 0001 and 0002 created them. pg_catalog stays the implicit first schema,
-- which is where chain_audit's unqualified built-in calls (sha256, encode,
-- convert_to, hashtextextended, pg_advisory_xact_lock, coalesce, repeat,
-- to_char) already resolve. Listing pg_temp explicitly keeps the temporary
-- schema from being searched ahead of inventory.

begin;

-- Refuse to pin a different set of functions than the five named on #70.
do $$
declare
  n int;
begin
  select count(*) into n
  from pg_proc p
  join pg_namespace ns on ns.oid = p.pronamespace
  where ns.nspname = 'inventory'
    and p.prokind = 'f'
    and not p.prosecdef
    and (
      (p.proname = 'reject_change'      and p.pronargs = 0)
      or (p.proname = 'chain_audit'     and p.pronargs = 0)
      or (p.proname = 'current_user_id' and p.pronargs = 0)
      or (p.proname = 'is_member'       and p.pronargs = 1)
      or (p.proname = 'init_count_session' and p.pronargs = 0)
    );
  if n <> 5 then
    raise exception
      'expected the 5 invoker-rights helpers from 0001 and 0002 (reject_change, chain_audit, current_user_id, is_member, init_count_session), found %', n
      using errcode = '55000';
  end if;
end $$;

alter function inventory.reject_change()      set search_path = inventory, pg_temp;
alter function inventory.chain_audit()        set search_path = inventory, pg_temp;
alter function inventory.current_user_id()    set search_path = inventory, pg_temp;
alter function inventory.is_member(uuid)      set search_path = inventory, pg_temp;
alter function inventory.init_count_session() set search_path = inventory, pg_temp;

commit;

-- Rollback, if a human has applied this file and then decides to undo it.
-- Not executed by this file. RESET search_path removes only the setting
-- this file adds. Function bodies, grants, and the pins already present
-- on the SECURITY DEFINER functions stay as 0001 and 0002 left them.
--
-- begin;
-- alter function inventory.reject_change()      reset search_path;
-- alter function inventory.chain_audit()        reset search_path;
-- alter function inventory.current_user_id()    reset search_path;
-- alter function inventory.is_member(uuid)      reset search_path;
-- alter function inventory.init_count_session() reset search_path;
-- commit;
