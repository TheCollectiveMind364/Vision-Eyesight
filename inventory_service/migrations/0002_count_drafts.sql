-- Daily count drafts. Approved database design foundation; not deployed.
-- Platform decision: docs/decisions/2026-12-11-inventory-platform-architecture.md.
--
-- The flow Robbie described on December 7, 2026: the AI walks the count and
-- fills out a whole count sheet (a draft, like a pull request). A person opens
-- it, accepts it or changes a number or two, and submits. Every line then
-- posts to inventory at once, through the same confirm_change rules as
-- 0001: big variances still wait for a manager, and the AI still can't post
-- anything itself (N1).
--
--   count_assist  creates the draft and its lines (product + suggestion only).
--                 The database fills in the AI number and the on-hand at draft time.
--   a person      calls submit_count(session, edits). Unedited lines take the AI
--                 number; edited lines take the person's number. Each line posts
--                 as set_on_hand.
--
-- A line goes stale if stock moved after the draft was made (a delivery got
-- recorded mid-count, say). Stale lines don't post; everything else does.
-- Submitting again after looking at a stale line posts it against current stock.

begin;

create type inventory.count_status as enum ('draft', 'partially_posted', 'submitted', 'cancelled');
create type inventory.count_line_status as enum ('open', 'posted', 'pending_approval', 'stale');

create table inventory.count_sessions (
  id            uuid primary key default gen_random_uuid(),
  tenant_id     uuid not null references inventory.tenants(id),
  location_id   uuid,
  count_date    date not null default current_date,
  note          text,
  created_by_ai boolean not null default true,
  status        inventory.count_status not null default 'draft',
  created_at    timestamptz not null default now(),
  submitted_by  uuid,
  submitted_at  timestamptz,
  unique (tenant_id, id),
  foreign key (tenant_id, location_id) references inventory.locations (tenant_id, id)
);

create table inventory.count_lines (
  id                  uuid primary key default gen_random_uuid(),
  tenant_id           uuid not null,
  session_id          uuid not null,
  product_id          uuid not null,
  suggestion_id       uuid,
  suggested_quantity  integer check (suggested_quantity >= 0),   -- filled by trigger from the suggestion
  expected_on_hand    integer not null default 0,                -- filled by trigger from stock
  counted_quantity    integer check (counted_quantity >= 0),     -- what was posted
  edited              boolean not null default false,            -- person changed the AI number
  status              inventory.count_line_status not null default 'open',
  movement_id         uuid,
  approval_request_id uuid,
  unique (session_id, product_id),
  foreign key (tenant_id, session_id) references inventory.count_sessions (tenant_id, id),
  foreign key (tenant_id, product_id) references inventory.products (tenant_id, id),
  foreign key (tenant_id, suggestion_id) references inventory.suggestions (tenant_id, id)
);

-- The writer of a line can't choose the numbers that matter.
create function inventory.init_count_line() returns trigger
language plpgsql security definer set search_path = inventory, pg_temp as $$
begin
  if new.suggestion_id is not null then
    select suggested_quantity into new.suggested_quantity from inventory.suggestions
      where id = new.suggestion_id and tenant_id = new.tenant_id and product_id = new.product_id;
    if not found then
      raise exception 'suggestion does not match this product' using errcode = '22023';
    end if;
  else
    new.suggested_quantity := null;
  end if;
  if not exists (select 1 from inventory.count_sessions
                 where id = new.session_id and tenant_id = new.tenant_id and status = 'draft') then
    raise exception 'lines can only be added to a draft' using errcode = '22023';
  end if;
  select on_hand into new.expected_on_hand from inventory.stock_levels
    where product_id = new.product_id and tenant_id = new.tenant_id;
  new.counted_quantity := null;
  new.edited := false;
  new.status := 'open';
  new.movement_id := null;
  new.approval_request_id := null;
  return new;
end $$;
create trigger count_lines_init before insert on inventory.count_lines
  for each row execute function inventory.init_count_line();

create function inventory.init_count_session() returns trigger
language plpgsql as $$
begin
  new.status := 'draft';
  new.submitted_by := null;
  new.submitted_at := null;
  return new;
end $$;
create trigger count_sessions_init before insert on inventory.count_sessions
  for each row execute function inventory.init_count_session();

-- submit_count: a person reviews the draft and sends it.
-- p_edits: {"<line id>": <number>, ...} for the lines they changed.
-- Lines with no AI number must be in p_edits (someone has to say a number).
-- Returns counts of posted / pending / stale lines.
create function inventory.submit_count(p_session uuid, p_edits jsonb default '{}'::jsonb, p_note text default null)
returns jsonb
language plpgsql security definer set search_path = inventory, pg_temp as $$
declare
  sess inventory.count_sessions%rowtype;
  uid uuid;
  ln record;
  final integer;
  current_qty integer;
  res jsonb;
  n_posted int := 0; n_pending int := 0; n_stale int := 0;
  reason text;
begin
  select * into sess from inventory.count_sessions where id = p_session for update;
  if not found then
    raise exception 'count was not found' using errcode = 'P0002';
  end if;
  uid := inventory.require_member(sess.tenant_id, array['staff','manager','owner']::inventory.member_role[]);
  if sess.status not in ('draft', 'partially_posted') then
    raise exception 'count was already submitted' using errcode = '22023';
  end if;
  if jsonb_typeof(coalesce(p_edits, '{}'::jsonb)) <> 'object' then
    raise exception 'edits must be an object of line id to number' using errcode = '22023';
  end if;
  if exists (select 1 from jsonb_object_keys(coalesce(p_edits, '{}'::jsonb)) k
             where not exists (select 1 from inventory.count_lines where session_id = p_session and id::text = k)) then
    raise exception 'an edit refers to a line that is not in this count' using errcode = '22023';
  end if;

  reason := 'Count ' || sess.count_date || coalesce(': ' || nullif(trim(coalesce(p_note, sess.note)), ''), '');

  for ln in select * from inventory.count_lines
            where session_id = p_session and status in ('open', 'stale')
            order by id for update loop
    if p_edits ? ln.id::text then
      if jsonb_typeof(p_edits -> ln.id::text) <> 'number' or (p_edits ->> ln.id::text)::numeric < 0
         or (p_edits ->> ln.id::text)::numeric <> trunc((p_edits ->> ln.id::text)::numeric) then
        raise exception 'count for line % must be a whole number of 0 or more', ln.id using errcode = '22023';
      end if;
      final := (p_edits ->> ln.id::text)::integer;
    elsif ln.suggested_quantity is not null then
      final := ln.suggested_quantity;
    else
      raise exception 'line % has no AI number; enter a count for it', ln.id using errcode = '22023';
    end if;

    -- A person who resubmits a stale line has seen the flag: post it against current stock.
    if ln.status = 'stale' then
      select on_hand into current_qty from inventory.stock_levels where product_id = ln.product_id;
      update inventory.count_lines set expected_on_hand = current_qty where id = ln.id;
      ln.expected_on_hand := current_qty;
    end if;

    begin
      res := inventory.confirm_change(
        sess.tenant_id, ln.product_id, 'set_on_hand', final, ln.expected_on_hand, reason,
        'count:' || ln.id || ':' || ln.expected_on_hand,
        case when ln.suggestion_id is not null then 'ai_assisted' else 'manual' end::inventory.source,
        ln.suggestion_id);
    exception when sqlstate '40001' then
      update inventory.count_lines set status = 'stale' where id = ln.id;
      n_stale := n_stale + 1;
      continue;
    end;

    update inventory.count_lines
       set counted_quantity = final,
           edited = (ln.suggested_quantity is distinct from final),
           status = case when res->>'status' = 'recorded' then 'posted' else 'pending_approval' end::inventory.count_line_status,
           movement_id = (res->>'movement_id')::uuid,
           approval_request_id = (res->>'request_id')::uuid
     where id = ln.id;
    if res->>'status' = 'recorded' then n_posted := n_posted + 1; else n_pending := n_pending + 1; end if;
  end loop;

  update inventory.count_sessions
     set status = case when n_stale > 0 then 'partially_posted' else 'submitted' end::inventory.count_status,
         submitted_by = uid, submitted_at = now(), note = coalesce(nullif(trim(p_note), ''), note)
   where id = p_session;

  perform inventory.write_audit(sess.tenant_id, 'count.submitted', p_session, jsonb_build_object(
    'submitted_by', uid, 'posted', n_posted, 'pending_approval', n_pending, 'stale', n_stale,
    'edited_lines', (select count(*) from inventory.count_lines where session_id = p_session and edited)));

  return jsonb_build_object(
    'status', case when n_stale > 0 then 'partially_posted' else 'submitted' end,
    'posted', n_posted, 'pending_approval', n_pending, 'stale', n_stale);
end $$;

-- cancel_count: a manager throws a draft away. Nothing posted is undone.
create function inventory.cancel_count(p_session uuid, p_reason text) returns void
language plpgsql security definer set search_path = inventory, pg_temp as $$
declare
  sess inventory.count_sessions%rowtype;
begin
  select * into sess from inventory.count_sessions where id = p_session for update;
  if not found then raise exception 'count was not found' using errcode = 'P0002'; end if;
  perform inventory.require_member(sess.tenant_id, array['manager','owner']::inventory.member_role[]);
  if sess.status <> 'draft' then
    raise exception 'only an unsubmitted draft can be cancelled' using errcode = '22023';
  end if;
  if p_reason is null or length(trim(p_reason)) = 0 then
    raise exception 'a reason is required' using errcode = '22023';
  end if;
  update inventory.count_sessions set status = 'cancelled' where id = p_session;
  perform inventory.write_audit(sess.tenant_id, 'count.cancelled', p_session,
    jsonb_build_object('reason', trim(p_reason)));
end $$;

-- ---------------------------------------------------------------- RLS + grants
alter table inventory.count_sessions enable row level security;
alter table inventory.count_lines    enable row level security;
alter table inventory.count_sessions force row level security;
alter table inventory.count_lines    force row level security;

create policy member_read on inventory.count_sessions for select to authenticated using (inventory.is_member(tenant_id));
create policy member_read on inventory.count_lines    for select to authenticated using (inventory.is_member(tenant_id));
create policy assist_insert on inventory.count_sessions for insert to count_assist with check (true);
create policy assist_insert on inventory.count_lines    for insert to count_assist with check (true);

revoke all on inventory.count_sessions, inventory.count_lines from public, anon, authenticated, count_assist;
revoke all on function inventory.submit_count(uuid, jsonb, text), inventory.cancel_count(uuid, text),
  inventory.init_count_line(), inventory.init_count_session() from public;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'revoke all on inventory.count_sessions, inventory.count_lines from service_role';
  end if;
end $$;

grant select on inventory.count_sessions, inventory.count_lines to authenticated;
grant insert (id, tenant_id, location_id, count_date, note) on inventory.count_sessions to count_assist;
grant insert (tenant_id, session_id, product_id, suggestion_id) on inventory.count_lines to count_assist;
-- The worker reads back its own suggestions to attach them to lines. Not stock, not records.
create policy assist_read on inventory.suggestions for select to count_assist using (true);
grant select (id, tenant_id, product_id, suggested_quantity) on inventory.suggestions to count_assist;

grant execute on function inventory.submit_count(uuid, jsonb, text) to authenticated;
grant execute on function inventory.cancel_count(uuid, text) to authenticated;

commit;
