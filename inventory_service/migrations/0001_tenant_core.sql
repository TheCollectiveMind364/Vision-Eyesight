-- INV-10 — tenant core: isolated businesses, append-only stock records,
-- human-only approval. Architecture approved by D-INV-01A and policy approved by D-INV-03.
-- The Supabase project is provisioned; verify this migration is applied to the live project before enabling mobile inventory access.
--
-- Target: Supabase Postgres (also runs on plain Postgres 15+ with the
-- auth shim in inventory_service/tests/supabase_shim.sql).
--
-- Rules this file enforces in the database, not the UI
-- (docs/research/inventory/INVENTORY_BUILD_PLAN.md section 2, PR #58):
--   N1  AI never writes a record. The count_assist role can insert
--       suggestions only. No role has INSERT/UPDATE/DELETE on stock,
--       movements, approvals, or audit. Only the functions below write them,
--       and they refuse callers without a signed-in human member.
--   N2  A named human approves. Every movement stores auth.uid() of the
--       person who confirmed it, plus the approver when the threshold needs one.
--   N3  Every change is audited. audit_log is append-only and hash-chained
--       per tenant (INV-11 groundwork; the signed daily anchor is INV-11).
--   N4  Tenants are isolated. Every tenant table has FORCE ROW LEVEL SECURITY.
--
-- Matches the mobile apps (apps/collective-vision-*/.../Inventory*):
--   operations set_on_hand / receive / deduct; expected current quantity must
--   match; approval threshold = abs delta >= 10 OR delta*100/max(before,1) >= 20
--   (InventoryApprovalPolicy); reversals are new rows, never edits.

begin;

-- ---------------------------------------------------------------- roles
-- count_assist: the AI worker's database role (INV-15). Suggestions only.
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'count_assist') then
    create role count_assist nologin;
  end if;
end $$;

create schema if not exists inventory;
revoke all on schema inventory from public;
grant usage on schema inventory to authenticated, count_assist;

-- ---------------------------------------------------------------- types
create type inventory.member_role as enum ('staff', 'manager', 'owner');
create type inventory.operation   as enum ('set_on_hand', 'receive', 'deduct');
create type inventory.source      as enum ('manual', 'barcode', 'import', 'glasses', 'integration', 'ai_assisted');
create type inventory.request_status as enum ('pending', 'approved', 'rejected');

-- ---------------------------------------------------------------- tables
create table inventory.tenants (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (length(trim(name)) > 0),
  created_at  timestamptz not null default now()
);

create table inventory.memberships (
  tenant_id   uuid not null references inventory.tenants(id),
  user_id     uuid not null,             -- auth.users(id) in Supabase
  role        inventory.member_role not null,
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  primary key (tenant_id, user_id)
);

-- One row per tenant. Defaults copy InventoryApprovalPolicy.
-- two_person_rule: when true, a manager cannot approve their own request.
-- The default is an open decision (INV-03).
create table inventory.approval_policies (
  tenant_id           uuid primary key references inventory.tenants(id),
  absolute_threshold  integer not null default 10 check (absolute_threshold > 0),
  percent_threshold   integer not null default 20 check (percent_threshold > 0),
  two_person_rule     boolean not null default false
);

create table inventory.locations (
  id          uuid primary key default gen_random_uuid(),
  tenant_id   uuid not null references inventory.tenants(id),
  name        text not null check (length(trim(name)) > 0),
  unique (tenant_id, id)
);
create unique index locations_name_uq on inventory.locations (tenant_id, lower(trim(name)));

-- Products keep one home location, as the apps do today.
create table inventory.products (
  id           uuid primary key default gen_random_uuid(),
  tenant_id    uuid not null references inventory.tenants(id),
  location_id  uuid not null,
  name         text not null check (length(trim(name)) > 0),
  sku          text not null check (length(trim(sku)) > 0),
  barcode      text,
  description  text,
  created_at   timestamptz not null default now(),
  unique (tenant_id, id),
  foreign key (tenant_id, location_id) references inventory.locations (tenant_id, id)
);
create unique index products_sku_uq     on inventory.products (tenant_id, lower(trim(sku)));
create unique index products_barcode_uq on inventory.products (tenant_id, lower(trim(barcode)))
  where barcode is not null and length(trim(barcode)) > 0;

-- Current on-hand. Written only by the functions below.
create table inventory.stock_levels (
  product_id  uuid primary key,
  tenant_id   uuid not null,
  on_hand     integer not null default 0 check (on_hand >= 0),
  version     bigint  not null default 0,
  updated_at  timestamptz not null default now(),
  foreign key (tenant_id, product_id) references inventory.products (tenant_id, id)
);

-- AI output. Has no effect on stock (N1).
create table inventory.suggestions (
  id                  uuid primary key default gen_random_uuid(),
  tenant_id           uuid not null,
  product_id          uuid not null,
  suggested_quantity  integer not null check (suggested_quantity >= 0),
  confidence          numeric(4,3) check (confidence between 0 and 1),
  model_ref           text not null,     -- pinned model id, never "-latest"
  prompt_version      text not null,
  evidence            jsonb not null default '{}'::jsonb,  -- frame refs, boxes; no raw images
  hidden_stock_possible boolean not null default false,
  created_at          timestamptz not null default now(),
  unique (tenant_id, id),
  foreign key (tenant_id, product_id) references inventory.products (tenant_id, id)
);

-- Changes over the threshold wait here for a manager (manager-approval-auth-contract.md).
create table inventory.approval_requests (
  id                  uuid primary key default gen_random_uuid(),
  tenant_id           uuid not null,
  product_id          uuid not null,
  operation           inventory.operation not null,
  entered_quantity    integer not null check (entered_quantity >= 0),
  previous_quantity   integer not null check (previous_quantity >= 0),
  requested_quantity  integer not null check (requested_quantity >= 0),
  stock_version       bigint not null,
  reason              text not null check (length(trim(reason)) > 0),
  source              inventory.source not null,
  suggestion_id       uuid,
  submitted_by        uuid not null,
  submitted_at        timestamptz not null default now(),
  status              inventory.request_status not null default 'pending',
  decided_by          uuid,
  decision_reason     text,
  decided_at          timestamptz,
  idempotency_key     text not null,
  unique (tenant_id, id),
  unique (tenant_id, idempotency_key),
  foreign key (tenant_id, product_id) references inventory.products (tenant_id, id),
  foreign key (tenant_id, suggestion_id) references inventory.suggestions (tenant_id, id)
);

-- The record. Append-only; fixed by a reversal row, never by an edit.
create table inventory.inventory_movements (
  id                    uuid primary key default gen_random_uuid(),
  tenant_id             uuid not null,
  product_id            uuid not null,
  location_id           uuid not null,
  operation             inventory.operation not null,
  quantity              integer not null check (quantity >= 0),
  previous_quantity     integer not null check (previous_quantity >= 0),
  new_quantity          integer not null check (new_quantity >= 0),
  delta                 integer not null,
  reason                text not null check (length(trim(reason)) > 0),
  source                inventory.source not null,
  confirmed_by          uuid not null,     -- the human who confirmed (N2)
  approved_by           uuid,              -- manager, when the threshold required one
  approval_request_id   uuid,
  suggestion_id         uuid,
  suggested_quantity    integer,           -- what the AI said, for the edit diff (N3)
  reversal_of_movement_id uuid unique,     -- one reversal per movement
  idempotency_key       text not null,
  occurred_at           timestamptz not null default now(),  -- server time
  check (delta = new_quantity - previous_quantity),
  unique (tenant_id, id),
  unique (tenant_id, idempotency_key),
  foreign key (tenant_id, product_id) references inventory.products (tenant_id, id),
  foreign key (tenant_id, location_id) references inventory.locations (tenant_id, id),
  foreign key (tenant_id, approval_request_id) references inventory.approval_requests (tenant_id, id),
  foreign key (tenant_id, suggestion_id) references inventory.suggestions (tenant_id, id),
  foreign key (tenant_id, reversal_of_movement_id) references inventory.inventory_movements (tenant_id, id)
);

-- Append-only, hash-chained per tenant.
create table inventory.audit_log (
  id          bigserial primary key,
  tenant_id   uuid not null references inventory.tenants(id),
  seq         bigint not null,
  event_type  text not null,
  entity_id   uuid,
  actor_id    uuid,
  payload     jsonb not null,
  occurred_at timestamptz not null default now(),
  prev_hash   text not null,
  row_hash    text not null,
  unique (tenant_id, seq)
);

-- ---------------------------------------------------------------- guards
-- Belt and braces: even the table owner cannot edit history by accident.
create function inventory.reject_change() returns trigger
language plpgsql as $$
begin
  raise exception '% is append-only', tg_table_name using errcode = 'P0001';
end $$;

create trigger movements_append_only before update or delete on inventory.inventory_movements
  for each row execute function inventory.reject_change();
create trigger audit_append_only before update or delete on inventory.audit_log
  for each row execute function inventory.reject_change();

-- A product's stock row and its tenant's policy row appear automatically.
create function inventory.init_stock() returns trigger
language plpgsql security definer set search_path = inventory, pg_temp as $$
begin
  insert into inventory.stock_levels (product_id, tenant_id) values (new.id, new.tenant_id);
  return new;
end $$;
create trigger products_init_stock after insert on inventory.products
  for each row execute function inventory.init_stock();

create function inventory.init_policy() returns trigger
language plpgsql security definer set search_path = inventory, pg_temp as $$
begin
  insert into inventory.approval_policies (tenant_id) values (new.id);
  return new;
end $$;
create trigger tenants_init_policy after insert on inventory.tenants
  for each row execute function inventory.init_policy();

-- Hash chain: row_hash = sha256(prev_hash || canonical row). Per-tenant lock
-- keeps seq gapless under concurrency.
create function inventory.chain_audit() returns trigger
language plpgsql as $$
declare
  last record;
begin
  perform pg_advisory_xact_lock(hashtextextended(new.tenant_id::text, 42));
  select seq, row_hash into last from inventory.audit_log
    where tenant_id = new.tenant_id order by seq desc limit 1;
  new.seq := coalesce(last.seq, 0) + 1;
  new.prev_hash := coalesce(last.row_hash, repeat('0', 64));
  new.row_hash := encode(sha256(convert_to(
      new.prev_hash || '|' || new.tenant_id || '|' || new.seq || '|' || new.event_type || '|' ||
      coalesce(new.entity_id::text, '') || '|' || coalesce(new.actor_id::text, '') || '|' ||
      new.payload::text || '|' || to_char(new.occurred_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
    'UTF8')), 'hex');
  return new;
end $$;
create trigger audit_chain before insert on inventory.audit_log
  for each row execute function inventory.chain_audit();

-- ---------------------------------------------------------------- helpers
create function inventory.current_user_id() returns uuid
language sql stable as $$ select auth.uid() $$;

-- SECURITY DEFINER so RLS policies can call it without recursing into memberships.
create function inventory.has_role(p_tenant uuid, p_roles inventory.member_role[])
returns boolean
language sql stable security definer set search_path = inventory, pg_temp as $$
  select exists (
    select 1 from inventory.memberships
    where tenant_id = p_tenant and user_id = auth.uid() and active and role = any (p_roles)
  )
$$;

create function inventory.is_member(p_tenant uuid) returns boolean
language sql stable as $$
  select inventory.has_role(p_tenant, array['staff','manager','owner']::inventory.member_role[])
$$;

create function inventory.needs_approval(p_tenant uuid, p_before integer, p_after integer)
returns boolean
language sql stable security definer set search_path = inventory, pg_temp as $$
  select case
    when abs(p_after - p_before) = 0 then false
    else abs(p_after - p_before) >= pol.absolute_threshold
      or abs(p_after - p_before)::numeric * 100 / greatest(p_before, 1) >= pol.percent_threshold
  end
  from inventory.approval_policies pol where pol.tenant_id = p_tenant
$$;

create function inventory.write_audit(p_tenant uuid, p_event text, p_entity uuid, p_payload jsonb)
returns void
language sql security definer set search_path = inventory, pg_temp as $$
  insert into inventory.audit_log (tenant_id, event_type, entity_id, actor_id, payload, seq, prev_hash, row_hash)
  values (p_tenant, p_event, p_entity, auth.uid(), p_payload, 0, '', '')
$$;

-- Caller must be a signed-in human with an active membership. This is what
-- shuts out the AI worker and any service key with no user session.
create function inventory.require_member(p_tenant uuid, p_roles inventory.member_role[])
returns uuid
language plpgsql stable security definer set search_path = inventory, pg_temp as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'a signed-in person is required' using errcode = '42501';
  end if;
  if not inventory.has_role(p_tenant, p_roles) then
    raise exception 'not allowed for this business' using errcode = '42501';
  end if;
  return uid;
end $$;

-- Writes one movement and its audit row. Internal: no EXECUTE grant.
create function inventory._apply_movement(
  p_tenant uuid, p_product uuid, p_operation inventory.operation, p_quantity integer,
  p_before integer, p_after integer, p_reason text, p_source inventory.source,
  p_confirmed_by uuid, p_approved_by uuid, p_request uuid, p_suggestion uuid,
  p_reversal_of uuid, p_idempotency_key text
) returns uuid
language plpgsql security definer set search_path = inventory, pg_temp as $$
declare
  mid uuid;
  loc uuid;
  sugg_qty integer;
begin
  select location_id into loc from inventory.products where id = p_product and tenant_id = p_tenant;
  if p_suggestion is not null then
    select suggested_quantity into sugg_qty from inventory.suggestions
      where id = p_suggestion and tenant_id = p_tenant and product_id = p_product;
    if not found then
      raise exception 'suggestion does not match this product' using errcode = '22023';
    end if;
  end if;

  insert into inventory.inventory_movements (
    tenant_id, product_id, location_id, operation, quantity, previous_quantity, new_quantity,
    delta, reason, source, confirmed_by, approved_by, approval_request_id, suggestion_id,
    suggested_quantity, reversal_of_movement_id, idempotency_key)
  values (
    p_tenant, p_product, loc, p_operation, p_quantity, p_before, p_after,
    p_after - p_before, trim(p_reason), p_source, p_confirmed_by, p_approved_by, p_request,
    p_suggestion, sugg_qty, p_reversal_of, p_idempotency_key)
  returning id into mid;

  update inventory.stock_levels
     set on_hand = p_after, version = version + 1, updated_at = now()
   where product_id = p_product and tenant_id = p_tenant;

  perform inventory.write_audit(p_tenant, 'movement.recorded', mid, jsonb_build_object(
    'product_id', p_product, 'operation', p_operation, 'quantity', p_quantity,
    'previous_quantity', p_before, 'new_quantity', p_after, 'source', p_source,
    'confirmed_by', p_confirmed_by, 'approved_by', p_approved_by,
    'approval_request_id', p_request, 'suggestion_id', p_suggestion,
    'suggested_quantity', sugg_qty, 'reversal_of', p_reversal_of, 'reason', trim(p_reason)));
  return mid;
end $$;

-- ---------------------------------------------------------------- API
-- confirm_change: a signed-in member confirms a stock change.
-- Under the threshold -> movement recorded now.
-- Over the threshold  -> pending approval request (manager decides),
--   unless the caller is a manager/owner and two_person_rule is off.
-- Retrying with the same idempotency key returns the first result.
-- Returns: {status: recorded|pending_approval, movement_id|request_id, new_quantity}
create function inventory.confirm_change(
  p_tenant uuid, p_product uuid, p_operation inventory.operation, p_quantity integer,
  p_expected_on_hand integer, p_reason text, p_idempotency_key text,
  p_source inventory.source default 'manual', p_suggestion uuid default null
) returns jsonb
language plpgsql security definer set search_path = inventory, pg_temp as $$
declare
  uid uuid := inventory.require_member(p_tenant, array['staff','manager','owner']::inventory.member_role[]);
  stock record;
  after_qty integer;
  is_manager boolean;
  two_person boolean;
  rid uuid;
  mid uuid;
begin
  if p_idempotency_key is null or length(trim(p_idempotency_key)) = 0 then
    raise exception 'idempotency key is required' using errcode = '22023';
  end if;

  -- Retry of something already done?
  select id, new_quantity into mid, after_qty from inventory.inventory_movements
    where tenant_id = p_tenant and idempotency_key = p_idempotency_key;
  if found then
    return jsonb_build_object('status', 'recorded', 'movement_id', mid, 'new_quantity', after_qty, 'replayed', true);
  end if;
  select id, requested_quantity into rid, after_qty from inventory.approval_requests
    where tenant_id = p_tenant and idempotency_key = p_idempotency_key;
  if found then
    return jsonb_build_object('status', 'pending_approval', 'request_id', rid, 'new_quantity', after_qty, 'replayed', true);
  end if;

  if p_reason is null or length(trim(p_reason)) = 0 then
    raise exception 'a reason is required for the stock change' using errcode = '22023';
  end if;
  if p_quantity is null or p_quantity < 0 then
    raise exception 'quantity cannot be negative' using errcode = '22023';
  end if;
  if p_operation <> 'set_on_hand' and p_quantity = 0 then
    raise exception 'receive and deduct quantities must be greater than zero' using errcode = '22023';
  end if;
  if p_source = 'ai_assisted' and p_suggestion is null then
    raise exception 'ai_assisted changes must reference a suggestion' using errcode = '22023';
  end if;
  -- Checked here so both the direct path and the approval-queue path enforce it.
  if p_suggestion is not null and not exists (
       select 1 from inventory.suggestions
       where id = p_suggestion and tenant_id = p_tenant and product_id = p_product) then
    raise exception 'suggestion does not match this product' using errcode = '22023';
  end if;

  select s.on_hand, s.version into stock from inventory.stock_levels s
    where s.product_id = p_product and s.tenant_id = p_tenant for update;
  if not found then
    raise exception 'product was not found' using errcode = 'P0002';
  end if;
  if stock.on_hand <> p_expected_on_hand then
    raise exception 'stock changed since this review was prepared; refresh and try again' using errcode = '40001';
  end if;

  after_qty := case p_operation
    when 'set_on_hand' then p_quantity
    when 'receive'     then stock.on_hand + p_quantity
    when 'deduct'      then stock.on_hand - p_quantity
  end;
  if after_qty < 0 then
    raise exception 'cannot deduct more than is on hand' using errcode = '22023';
  end if;

  is_manager := inventory.has_role(p_tenant, array['manager','owner']::inventory.member_role[]);
  select two_person_rule into two_person from inventory.approval_policies where tenant_id = p_tenant;

  if inventory.needs_approval(p_tenant, stock.on_hand, after_qty) and (not is_manager or two_person) then
    insert into inventory.approval_requests (
      tenant_id, product_id, operation, entered_quantity, previous_quantity, requested_quantity,
      stock_version, reason, source, suggestion_id, submitted_by, idempotency_key)
    values (
      p_tenant, p_product, p_operation, p_quantity, stock.on_hand, after_qty,
      stock.version, trim(p_reason), p_source, p_suggestion, uid, p_idempotency_key)
    returning id into rid;
    perform inventory.write_audit(p_tenant, 'approval.requested', rid, jsonb_build_object(
      'product_id', p_product, 'operation', p_operation, 'previous_quantity', stock.on_hand,
      'requested_quantity', after_qty, 'submitted_by', uid, 'reason', trim(p_reason)));
    return jsonb_build_object('status', 'pending_approval', 'request_id', rid, 'new_quantity', after_qty);
  end if;

  mid := inventory._apply_movement(
    p_tenant, p_product, p_operation, p_quantity, stock.on_hand, after_qty, p_reason, p_source,
    uid,
    case when inventory.needs_approval(p_tenant, stock.on_hand, after_qty) then uid end,
    null, p_suggestion, null, p_idempotency_key);
  return jsonb_build_object('status', 'recorded', 'movement_id', mid, 'new_quantity', after_qty);
end $$;

-- decide_approval: a manager approves or rejects a pending request.
-- Rejected if stock moved since the request (contract: "stale count").
create function inventory.decide_approval(
  p_request uuid, p_approve boolean, p_reason text
) returns jsonb
language plpgsql security definer set search_path = inventory, pg_temp as $$
declare
  req inventory.approval_requests%rowtype;
  uid uuid;
  stock record;
  two_person boolean;
  mid uuid;
begin
  select * into req from inventory.approval_requests where id = p_request for update;
  if not found then
    raise exception 'request was not found' using errcode = 'P0002';
  end if;
  uid := inventory.require_member(req.tenant_id, array['manager','owner']::inventory.member_role[]);

  if req.status <> 'pending' then
    raise exception 'request was already decided' using errcode = '22023';
  end if;
  if p_reason is null or length(trim(p_reason)) = 0 then
    raise exception 'a decision reason is required' using errcode = '22023';
  end if;
  select two_person_rule into two_person from inventory.approval_policies where tenant_id = req.tenant_id;
  if two_person and uid = req.submitted_by then
    raise exception 'a different manager must decide this request' using errcode = '42501';
  end if;

  if p_approve then
    select on_hand, version into stock from inventory.stock_levels
      where product_id = req.product_id and tenant_id = req.tenant_id for update;
    if stock.version <> req.stock_version then
      raise exception 'stock changed after this request was submitted' using errcode = '40001';
    end if;
    mid := inventory._apply_movement(
      req.tenant_id, req.product_id, req.operation, req.entered_quantity, req.previous_quantity,
      req.requested_quantity, req.reason, req.source, req.submitted_by, uid, req.id,
      req.suggestion_id, null, 'approval:' || req.id);
  end if;

  update inventory.approval_requests
     set status = case when p_approve then 'approved' else 'rejected' end::inventory.request_status,
         decided_by = uid, decision_reason = trim(p_reason), decided_at = now()
   where id = req.id;
  perform inventory.write_audit(req.tenant_id, 'approval.decided', req.id, jsonb_build_object(
    'approved', p_approve, 'decided_by', uid, 'reason', trim(p_reason), 'movement_id', mid));

  return jsonb_build_object('status', case when p_approve then 'approved' else 'rejected' end,
                            'movement_id', mid);
end $$;

-- reverse_movement: undo a movement with a new row. Manager/owner only
-- (OPINION; the apps let any actor reverse — listed as an INV-03 decision).
create function inventory.reverse_movement(p_movement uuid, p_reason text, p_idempotency_key text)
returns jsonb
language plpgsql security definer set search_path = inventory, pg_temp as $$
declare
  orig inventory.inventory_movements%rowtype;
  uid uuid;
  stock record;
  after_qty integer;
  mid uuid;
begin
  select * into orig from inventory.inventory_movements where id = p_movement;
  if not found then
    raise exception 'movement was not found' using errcode = 'P0002';
  end if;
  uid := inventory.require_member(orig.tenant_id, array['manager','owner']::inventory.member_role[]);

  select id into mid from inventory.inventory_movements
    where tenant_id = orig.tenant_id and idempotency_key = p_idempotency_key;
  if found then
    return jsonb_build_object('status', 'recorded', 'movement_id', mid, 'replayed', true);
  end if;
  if p_reason is null or length(trim(p_reason)) = 0 then
    raise exception 'a reason is required' using errcode = '22023';
  end if;
  if orig.reversal_of_movement_id is not null then
    raise exception 'a reversal cannot itself be reversed; record a new change' using errcode = '22023';
  end if;
  if exists (select 1 from inventory.inventory_movements where reversal_of_movement_id = orig.id) then
    raise exception 'movement was already reversed' using errcode = '22023';
  end if;

  select on_hand, version into stock from inventory.stock_levels
    where product_id = orig.product_id and tenant_id = orig.tenant_id for update;
  if stock.on_hand <> orig.new_quantity then
    raise exception 'stock changed after this movement; reverse the later changes first' using errcode = '40001';
  end if;
  after_qty := stock.on_hand - orig.delta;
  if after_qty < 0 then
    raise exception 'reversal would make stock negative' using errcode = '22023';
  end if;

  mid := inventory._apply_movement(
    orig.tenant_id, orig.product_id, orig.operation, abs(orig.delta), stock.on_hand, after_qty,
    'REVERSAL of ' || orig.id || ': ' || trim(p_reason), orig.source, uid, uid, null, null,
    orig.id, p_idempotency_key);
  return jsonb_build_object('status', 'recorded', 'movement_id', mid, 'new_quantity', after_qty);
end $$;

-- ---------------------------------------------------------------- RLS
alter table inventory.tenants             enable row level security;
alter table inventory.memberships         enable row level security;
alter table inventory.approval_policies   enable row level security;
alter table inventory.locations           enable row level security;
alter table inventory.products            enable row level security;
alter table inventory.stock_levels        enable row level security;
alter table inventory.suggestions         enable row level security;
alter table inventory.approval_requests   enable row level security;
alter table inventory.inventory_movements enable row level security;
alter table inventory.audit_log           enable row level security;

alter table inventory.tenants             force row level security;
alter table inventory.memberships         force row level security;
alter table inventory.approval_policies   force row level security;
alter table inventory.locations           force row level security;
alter table inventory.products            force row level security;
alter table inventory.stock_levels        force row level security;
alter table inventory.suggestions         force row level security;
alter table inventory.approval_requests   force row level security;
alter table inventory.inventory_movements force row level security;
alter table inventory.audit_log           force row level security;

-- Read: members see their own business only.
create policy member_read on inventory.tenants           for select to authenticated using (inventory.is_member(id));
create policy member_read on inventory.memberships       for select to authenticated using (inventory.is_member(tenant_id));
create policy member_read on inventory.approval_policies for select to authenticated using (inventory.is_member(tenant_id));
create policy member_read on inventory.locations         for select to authenticated using (inventory.is_member(tenant_id));
create policy member_read on inventory.products          for select to authenticated using (inventory.is_member(tenant_id));
create policy member_read on inventory.stock_levels      for select to authenticated using (inventory.is_member(tenant_id));
create policy member_read on inventory.suggestions       for select to authenticated using (inventory.is_member(tenant_id));
create policy member_read on inventory.approval_requests for select to authenticated using (inventory.is_member(tenant_id));
create policy member_read on inventory.inventory_movements for select to authenticated using (inventory.is_member(tenant_id));
create policy manager_read on inventory.audit_log        for select to authenticated
  using (inventory.has_role(tenant_id, array['manager','owner']::inventory.member_role[]));

-- Catalog: managers and owners add and edit products and locations. No deletes.
create policy manager_insert on inventory.locations for insert to authenticated
  with check (inventory.has_role(tenant_id, array['manager','owner']::inventory.member_role[]));
create policy manager_update on inventory.locations for update to authenticated
  using (inventory.has_role(tenant_id, array['manager','owner']::inventory.member_role[]))
  with check (inventory.has_role(tenant_id, array['manager','owner']::inventory.member_role[]));
create policy manager_insert on inventory.products for insert to authenticated
  with check (inventory.has_role(tenant_id, array['manager','owner']::inventory.member_role[]));
create policy manager_update on inventory.products for update to authenticated
  using (inventory.has_role(tenant_id, array['manager','owner']::inventory.member_role[]))
  with check (inventory.has_role(tenant_id, array['manager','owner']::inventory.member_role[]));

-- The AI worker writes suggestions and reads the catalog it needs. Nothing else.
-- Tenant scoping for the worker is per job in the worker (INV-15); OPINION:
-- move to a per-tenant worker credential before Facility tier (INV-31).
create policy assist_insert on inventory.suggestions for insert to count_assist with check (true);
create policy assist_read   on inventory.products    for select to count_assist using (true);

-- ---------------------------------------------------------------- grants
revoke all on all tables    in schema inventory from public, anon, authenticated, count_assist;
revoke all on all sequences in schema inventory from public, anon, authenticated, count_assist;
revoke all on all functions in schema inventory from public, anon, authenticated, count_assist;
-- service_role in Supabase has BYPASSRLS, but BYPASSRLS does not bypass GRANTs.
-- It gets nothing here, so a leaked service key cannot write records either.
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'revoke all on all tables in schema inventory from service_role';
    execute 'revoke all on all functions in schema inventory from service_role';
  end if;
end $$;

grant select on inventory.tenants, inventory.memberships, inventory.approval_policies,
  inventory.locations, inventory.products, inventory.stock_levels, inventory.suggestions,
  inventory.approval_requests, inventory.inventory_movements, inventory.audit_log
  to authenticated;
grant insert, update (name) on inventory.locations to authenticated;
grant insert (tenant_id, location_id, name, sku, barcode, description),
      update (location_id, name, sku, barcode, description)
  on inventory.products to authenticated;

grant insert (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version,
              evidence, hidden_stock_possible)
  on inventory.suggestions to count_assist;
grant select (id, tenant_id, location_id, name, sku, barcode, description)
  on inventory.products to count_assist;

-- Only people (authenticated) may call the write API. count_assist and
-- service_role get no EXECUTE, so they cannot forge a session and call it.
grant execute on function inventory.confirm_change(uuid, uuid, inventory.operation, integer, integer, text, text, inventory.source, uuid) to authenticated;
grant execute on function inventory.decide_approval(uuid, boolean, text) to authenticated;
grant execute on function inventory.reverse_movement(uuid, text, text) to authenticated;
-- Used inside RLS policies, so the caller needs EXECUTE.
grant execute on function inventory.is_member(uuid) to authenticated;
grant execute on function inventory.has_role(uuid, inventory.member_role[]) to authenticated;

commit;
