-- PROPOSAL ONLY. NOT DEPLOYED. DO NOT APPLY TO A LIVE OR REMOTE DATABASE.
--
-- Requires named human approval before anyone applies it, including to a
-- hosted Supabase project. Record the approver's name and the date in a
-- decision record. This file is not that approval.
--
-- Place: inventory_service/migrations/proposed/
-- inventory_service/tests/run_tests.sh applies migrations/*.sql only
-- (non-recursive). Leaving this file in proposed/ keeps it out of that loop
-- and out of CI. Do not move it to migrations/ until a later approved change
-- also updates the worker and the existing count_assist tests. Those tests
-- insert with no tenant claim; once this file is applied they fail closed.
--
-- Assumes 0001_tenant_core.sql and 0002_count_drafts.sql are already applied.
-- Does not edit those files. Does not drop their policies.
--
-- Why the new policies are RESTRICTIVE
-- Permissive policies for the same command are OR-ed. The policies in 0001
-- and 0002 use (true) / with check (true), so another permissive policy
-- would not constrain them. Restrictive policies are AND-ed with the
-- permissive ones, which narrows count_assist to the tenant_id claim.
-- Dropping the permissive policies without adding a replacement permissive
-- policy would deny count_assist entirely (restrictive policies do not
-- grant access on their own). This file leaves the permissive policies in
-- place so rollback is "drop what this file added."

begin;

-- Refuse to layer onto a schema that no longer has the audited permissive
-- policies. Qual and with_check are stored as the expression text "true".
do $$
declare
  n int;
begin
  select count(*) into n
  from pg_policies
  where schemaname = 'inventory'
    and permissive = 'PERMISSIVE'
    and 'count_assist' = any (roles)
    and (
      (tablename = 'products'        and policyname = 'assist_read'   and cmd = 'SELECT' and qual = 'true')
      or (tablename = 'suggestions'  and policyname = 'assist_insert' and cmd = 'INSERT' and with_check = 'true')
      or (tablename = 'suggestions'  and policyname = 'assist_read'   and cmd = 'SELECT' and qual = 'true')
      or (tablename = 'count_sessions' and policyname = 'assist_insert' and cmd = 'INSERT' and with_check = 'true')
      or (tablename = 'count_lines'  and policyname = 'assist_insert' and cmd = 'INSERT' and with_check = 'true')
    );
  if n <> 5 then
    raise exception
      'expected the 5 permissive count_assist policies from 0001 and 0002, found %', n
      using errcode = '55000';
  end if;
end $$;

-- Tenant id for this request, taken from the JWT claims object PostgREST
-- stores in request.jwt.claims. request.jwt.claim is the compatibility
-- setting Supabase's auth.jwt() also reads. This function does not replace
-- auth.jwt() and does not create anything in the auth schema.
--
-- Missing, empty, malformed, or non-uuid claims return null. Policies treat
-- null as no match, so the request sees no rows and inserts are rejected.
-- The JSON "role" field is not re-checked here: the policy is already
-- restricted TO count_assist, and PostgREST uses the role claim only to
-- SET LOCAL ROLE.
--
-- A direct SQL session can set this GUC itself. The claim is authoritative
-- only when a gateway verified the JWT and the worker cannot run set_config.
-- See docs/privacy/COUNT_ASSIST_TENANT_SCOPING_PROPOSAL.md.
create function inventory.count_assist_tenant() returns uuid
language plpgsql
stable
set search_path = pg_catalog, pg_temp
as $$
declare
  raw text;
  tenant text;
begin
  raw := nullif(pg_catalog.current_setting('request.jwt.claims', true), '');
  if raw is null then
    raw := nullif(pg_catalog.current_setting('request.jwt.claim', true), '');
  end if;
  if raw is null then
    return null;
  end if;
  begin
    tenant := nullif(raw::pg_catalog.jsonb ->> 'tenant_id', '');
  exception
    when invalid_text_representation then
      return null;
  end;
  if tenant is null then
    return null;
  end if;
  begin
    return tenant::uuid;
  exception
    when invalid_text_representation then
      return null;
  end;
end
$$;

revoke all on function inventory.count_assist_tenant() from public;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on function inventory.count_assist_tenant() from anon';
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'revoke all on function inventory.count_assist_tenant() from authenticated';
  end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'revoke all on function inventory.count_assist_tenant() from service_role';
  end if;
end $$;
grant execute on function inventory.count_assist_tenant() to count_assist;

-- Reads: 0001 products assist_read, 0002 suggestions assist_read.
create policy assist_tenant_read on inventory.products
  as restrictive for select to count_assist
  using (tenant_id = inventory.count_assist_tenant());

create policy assist_tenant_read on inventory.suggestions
  as restrictive for select to count_assist
  using (tenant_id = inventory.count_assist_tenant());

-- Inserts: 0001 suggestions, 0002 count_sessions and count_lines.
-- INSERT policies take WITH CHECK only. There is no existing row to filter.
create policy assist_tenant_insert on inventory.suggestions
  as restrictive for insert to count_assist
  with check (tenant_id = inventory.count_assist_tenant());

create policy assist_tenant_insert on inventory.count_sessions
  as restrictive for insert to count_assist
  with check (tenant_id = inventory.count_assist_tenant());

create policy assist_tenant_insert on inventory.count_lines
  as restrictive for insert to count_assist
  with check (tenant_id = inventory.count_assist_tenant());

-- PostgREST's authenticator (NOINHERIT on Supabase) must be allowed to
-- SET ROLE count_assist when the JWT role claim is count_assist.
-- The local test shim does not create authenticator; skip there.
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'authenticator') then
    execute 'grant count_assist to authenticator';
  end if;
end $$;

commit;

-- Rollback, if a human has applied this file and then decides to undo it.
-- Not executed by this file. Drops only the objects this file adds. The
-- permissive policies from 0001 and 0002 stay, which restores today's
-- count_assist behavior. Revoke the authenticator grant only after checking
-- it was not granted by some other change.
--
-- begin;
-- drop policy if exists assist_tenant_read on inventory.products;
-- drop policy if exists assist_tenant_read on inventory.suggestions;
-- drop policy if exists assist_tenant_insert on inventory.suggestions;
-- drop policy if exists assist_tenant_insert on inventory.count_sessions;
-- drop policy if exists assist_tenant_insert on inventory.count_lines;
-- drop function if exists inventory.count_assist_tenant();
-- revoke count_assist from authenticator;  -- only if this file granted it
-- commit;
