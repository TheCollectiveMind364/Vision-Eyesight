-- 2026-12-16. Worker credentials belong to one company. No login, secret or
-- binding is provisioned by this migration. An unbound session gets no rows.
begin;

-- Database administrators manage the mapping. Pin both OID and name so a
-- rename, or dropping and recreating a login by name, invalidates its grant.
create table inventory.count_worker_bindings (
  worker_oid  oid primary key,
  worker_name name not null unique,
  tenant_id   uuid not null references inventory.tenants(id)
);
create index count_worker_bindings_tenant on inventory.count_worker_bindings(tenant_id);
alter table inventory.count_worker_bindings enable row level security;
alter table inventory.count_worker_bindings force row level security;
revoke all on inventory.count_worker_bindings from public, anon, authenticated, count_assist, service_role;
grant select (tenant_id) on inventory.count_worker_bindings to count_assist;

-- SET ROLE changes current_user. Only the original session identity counts.
-- Neither request claims nor a writable session setting establishes authority.
create policy own_binding on inventory.count_worker_bindings for select to count_assist
  using (worker_name = session_user and worker_oid = (
    select oid from pg_catalog.pg_roles
    where rolname = session_user and rolcanlogin and not rolsuper and not rolbypassrls
      and not rolcreaterole and not rolcreatedb and not rolreplication
  ));

create function inventory.count_worker_tenant() returns uuid
language sql stable security invoker set search_path = pg_catalog, pg_temp as $$
  select (select tenant_id from inventory.count_worker_bindings)
$$;
revoke all on function inventory.count_worker_tenant() from public, anon, authenticated, service_role;
grant execute on function inventory.count_worker_tenant() to count_assist;

-- These restrictions intersect the existing permissive policies from
-- 0001 and 0002. They confer no additional read or write privileges.
create policy worker_company on inventory.products as restrictive for all to count_assist
  using (tenant_id = (select inventory.count_worker_tenant()))
  with check (tenant_id = (select inventory.count_worker_tenant()));
create policy worker_company on inventory.suggestions as restrictive for all to count_assist
  using (tenant_id = (select inventory.count_worker_tenant()))
  with check (tenant_id = (select inventory.count_worker_tenant()));
create policy worker_company on inventory.count_sessions as restrictive for all to count_assist
  using (tenant_id = (select inventory.count_worker_tenant()))
  with check (tenant_id = (select inventory.count_worker_tenant()));
create policy worker_company on inventory.count_lines as restrictive for all to count_assist
  using (tenant_id = (select inventory.count_worker_tenant()))
  with check (tenant_id = (select inventory.count_worker_tenant()));

-- WITH CHECK runs after BEFORE triggers. Reject wrong-company lines before
-- count_lines_init can look up a session, suggestion or stock as its owner.
create function inventory.check_count_worker_line() returns trigger
language plpgsql security invoker set search_path = pg_catalog, pg_temp as $$
begin
  if pg_catalog.pg_has_role(current_user, 'count_assist', 'usage')
     and not exists (select 1 from pg_catalog.pg_roles
                     where rolname = current_user and (rolsuper or rolbypassrls)) then
    if new.tenant_id is null or new.tenant_id is distinct from inventory.count_worker_tenant() then
      raise exception 'Worker cannot draft for this company' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;
revoke all on function inventory.check_count_worker_line() from public, anon, authenticated, count_assist, service_role;
-- PostgreSQL runs triggers for the same event in alphabetical order.
create trigger count_lines_company before insert on inventory.count_lines
  for each row execute function inventory.check_count_worker_line();

commit;
