-- Offline prototype only. Load into the disposable Lab after 0001 and 0002.
begin;
create schema job_private;
revoke all on schema job_private from public, authenticated, anon, count_assist;
create table job_private.access (
  company uuid, person uuid, site uuid,
  primary key (company, person, site),
  foreign key (company, person) references inventory.memberships(tenant_id,user_id),
  foreign key (company, site) references inventory.locations(tenant_id,id)
);
create table job_private.lookup (
  ticket uuid primary key default gen_random_uuid(),
  company uuid not null, person uuid not null, site uuid not null,
  barcode text not null, expires timestamptz not null,
  foreign key (company, person, site) references job_private.access on delete cascade
);
revoke all on all tables in schema job_private from public, authenticated, anon, count_assist;

-- A temporary revocation must invalidate outstanding tickets permanently.
create function job_private.cancel_pending() returns trigger
language plpgsql security definer set search_path = pg_catalog, pg_temp as $$
begin
  delete from job_private.lookup where company=old.tenant_id and person=old.user_id;
  return new;
end $$;
revoke all on function job_private.cancel_pending() from public, authenticated, anon, count_assist;
create trigger cancel_pending after update of active,role on inventory.memberships
  for each row when (old.active is distinct from new.active or old.role is distinct from new.role)
  execute function job_private.cancel_pending();

-- The model gets a result only. No direct catalog, suggestion or draft access.
create policy isolated on inventory.products as restrictive to count_assist using(false) with check(false);
create policy isolated on inventory.suggestions as restrictive to count_assist using(false) with check(false);
create policy isolated on inventory.count_sessions as restrictive to count_assist using(false) with check(false);
create policy isolated on inventory.count_lines as restrictive to count_assist using(false) with check(false);

create function job_private.require_access(c uuid, s uuid) returns void
language plpgsql set search_path = pg_catalog, pg_temp as $$
begin
  perform 1 from inventory.memberships m join job_private.access a
    on (m.tenant_id,m.user_id)=(a.company,a.person)
    where a.person=auth.uid() and a.company=c and a.site=s
      and m.active and m.role in ('manager','owner')
    for share of m,a;
  if not found then raise insufficient_privilege using message='Lookup unavailable'; end if;
end $$;

create function inventory.request_lookup(c uuid, s uuid, code text) returns uuid
language plpgsql security definer set search_path = pg_catalog, pg_temp as $$
declare token uuid;
begin
  perform job_private.require_access(c,s);
  if code is null or length(code) not between 1 and 64 or trim(code)='' then
    raise invalid_parameter_value;
  end if;
  insert into job_private.lookup(company,person,site,barcode,expires)
    values(c,auth.uid(),s,code,clock_timestamp()+interval '30 seconds')
    returning ticket into token;
  return token;
end $$;

-- Consume only for the original authenticated person and selected company and store.
-- No caller-supplied product, destination, role, SQL or replacement site.
create function inventory.consume_lookup(c uuid, selected_site uuid, token uuid)
returns table(product uuid, quantity integer)
language plpgsql security definer set search_path = pg_catalog, pg_temp as $$
declare j job_private.lookup;
begin
  select * into j from job_private.lookup
    where ticket=token and company=c and site=selected_site and person=auth.uid();
  if not found then raise insufficient_privilege using message='Lookup unavailable'; end if;
  perform job_private.require_access(j.company,j.site);
  delete from job_private.lookup where ticket=j.ticket and expires>clock_timestamp();
  if not found then raise insufficient_privilege using message='Lookup unavailable'; end if;
  return query select p.id,b.on_hand from inventory.products p
    join inventory.stock_levels b on (b.tenant_id,b.product_id)=(p.tenant_id,p.id)
    where p.tenant_id=j.company and p.location_id=j.site and p.barcode=j.barcode;
end $$;
revoke all on function job_private.require_access(uuid,uuid),
 inventory.request_lookup(uuid,uuid,text), inventory.consume_lookup(uuid,uuid,uuid)
 from public, anon, authenticated, count_assist;
grant execute on function inventory.request_lookup(uuid,uuid,text),
 inventory.consume_lookup(uuid,uuid,uuid) to authenticated;
commit;
