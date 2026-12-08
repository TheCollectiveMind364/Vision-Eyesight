-- INV-10 acceptance tests. Run with inventory_service/tests/run_tests.sh.
-- Synthetic data only. Every check raises on failure, so psql ON_ERROR_STOP
-- turns any failure into a non-zero exit.

\set ON_ERROR_STOP on
\set QUIET on
set client_min_messages = notice;
\o /dev/null

\set tA     '''00000000-0000-0000-0000-0000000000a1'''
\set tB     '''00000000-0000-0000-0000-0000000000b1'''
\set staffA '''00000000-0000-0000-0000-000000000a01'''
\set mgrA   '''00000000-0000-0000-0000-000000000a02'''
\set mgrA2  '''00000000-0000-0000-0000-000000000a03'''
\set staffB '''00000000-0000-0000-0000-000000000b01'''
\set locA   '''00000000-0000-0000-0000-00000000aa01'''
\set locB   '''00000000-0000-0000-0000-00000000bb01'''
\set milk   '''00000000-0000-0000-0000-00000000c001'''
\set cups   '''00000000-0000-0000-0000-00000000c002'''
\set bmilk  '''00000000-0000-0000-0000-00000000c0b1'''

-- ------------------------------------------------------------ helpers
create schema t;
grant usage on schema t to public;

create function t.ok(cond boolean, name text) returns void language plpgsql as $$
begin
  if cond is not true then raise exception 'FAIL: %', name; end if;
  raise notice 'ok - %', name;
end $$;

-- Runs sql as the current role; passes only if it fails with the given SQLSTATE.
create function t.throws(sql text, state text, name text) returns void language plpgsql as $$
begin
  begin
    execute sql;
  exception when others then
    if sqlstate = state then raise notice 'ok - %', name; return; end if;
    raise exception 'FAIL: % (expected %, got %: %)', name, state, sqlstate, sqlerrm;
  end;
  raise exception 'FAIL: % (expected error %, none raised)', name, state;
end $$;

create function t.as_user(uid text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', uid)::text, false)
$$;
create function t.no_user() returns void language sql as $$
  select set_config('request.jwt.claims', '', false)
$$;

-- Recomputes a tenant's audit chain with the same formula as the trigger.
create function t.chain_ok(p_tenant uuid) returns boolean language sql as $$
  with rows as (
    select *, lag(row_hash) over (order by seq) as expected_prev,
           row_number() over (order by seq) as n
    from inventory.audit_log where tenant_id = p_tenant
  )
  select bool_and(
    seq = n
    and prev_hash = coalesce(expected_prev, repeat('0', 64))
    and row_hash = encode(sha256(convert_to(
      prev_hash || '|' || tenant_id || '|' || seq || '|' || event_type || '|' ||
      coalesce(entity_id::text, '') || '|' || coalesce(actor_id::text, '') || '|' ||
      payload::text || '|' || to_char(occurred_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'UTF8')), 'hex'))
  from rows
$$;

grant execute on all functions in schema t to public;

-- ------------------------------------------------------------ fixtures (as owner)
insert into inventory.tenants (id, name) values (:tA, 'North Bench Creamery (synthetic)'), (:tB, 'Other Shop (synthetic)');
insert into inventory.memberships (tenant_id, user_id, role) values
  (:tA, :staffA, 'staff'), (:tA, :mgrA, 'manager'), (:tA, :mgrA2, 'manager'), (:tB, :staffB, 'staff');
insert into inventory.locations (id, tenant_id, name) values (:locA, :tA, 'Walk-in freezer'), (:locB, :tB, 'Back room');
insert into inventory.products (id, tenant_id, location_id, name, sku, barcode) values
  (:milk, :tA, :locA, 'Whole milk (gal)', 'MILK-1', '0001'),
  (:cups, :tA, :locA, 'Paper cups (sleeve)', 'CUP-12', null),
  (:bmilk, :tB, :locB, 'Whole milk (gal)', 'MILK-1', '0001');

select t.ok((select count(*) from inventory.stock_levels) = 3, 'stock row created for each product');
select t.ok((select count(*) from inventory.approval_policies) = 2, 'policy row created for each tenant');

-- ------------------------------------------------------------ threshold math = InventoryApprovalPolicy
select t.ok(not inventory.needs_approval(:tA, 100, 100), 'no change needs no approval');
select t.ok(not inventory.needs_approval(:tA, 100, 109), '9 of 100 (9%) under both thresholds');
select t.ok(inventory.needs_approval(:tA, 100, 110), '10 units meets the absolute threshold');
select t.ok(inventory.needs_approval(:tA, 5, 4), '1 of 5 (20%) meets the percent threshold');
select t.ok(not inventory.needs_approval(:tA, 6, 5), '1 of 6 (16.7%) under both');
select t.ok(inventory.needs_approval(:tA, 0, 1), 'from zero uses max(before,1), so 1 unit = 100%');

-- ------------------------------------------------------------ people: normal flow
set role authenticated;
select t.as_user(:staffA);

select t.ok(inventory.confirm_change(:tA, :milk, 'set_on_hand', 40, 0, 'opening count', 'k-open-milk')->>'status' = 'pending_approval',
            'staff opening count of 40 from 0 waits for a manager');
select t.ok((select on_hand from inventory.stock_levels where product_id = :milk) = 0, 'pending request does not change stock');

select t.throws(format('select inventory.decide_approval(%L, true, %L)',
  (select id from inventory.approval_requests where idempotency_key = 'k-open-milk'), 'ok'),
  '42501', 'staff cannot approve');

select t.as_user(:mgrA);
select t.ok(inventory.decide_approval((select id from inventory.approval_requests where idempotency_key = 'k-open-milk'), true, 'matches delivery')->>'status' = 'approved',
            'manager approves');
select t.ok((select on_hand from inventory.stock_levels where product_id = :milk) = 40, 'approved count lands in stock');
select t.ok((select confirmed_by = :staffA::uuid and approved_by = :mgrA::uuid
             from inventory.inventory_movements where product_id = :milk),
            'movement records who confirmed and who approved');

select t.as_user(:staffA);
select t.ok(inventory.confirm_change(:tA, :milk, 'deduct', 3, 40, 'used for horchata', 'k-d1')->>'status' = 'recorded',
            'small deduct (3 of 40) recorded straight away');
select t.ok((select approved_by is null and confirmed_by = :staffA::uuid
             from inventory.inventory_movements where idempotency_key = 'k-d1'),
            'under-threshold movement has a confirmer and no approver');
select t.ok((select on_hand from inventory.stock_levels where product_id = :milk) = 37, 'stock is 37');

-- Idempotent retry (offline queue resend).
select t.ok((inventory.confirm_change(:tA, :milk, 'deduct', 3, 40, 'used for horchata', 'k-d1')->>'replayed')::boolean,
            'same idempotency key replays instead of double-deducting');
select t.ok((select on_hand from inventory.stock_levels where product_id = :milk) = 37, 'stock still 37 after retry');

-- Validation copied from the apps.
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'deduct', 1, 40, 'x', 'k-stale')$$,
  '40001', 'stale expected quantity is rejected');
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'deduct', 38, 37, 'x', 'k-neg')$$,
  '22023', 'cannot deduct more than on hand');
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'receive', 0, 37, 'x', 'k-zero')$$,
  '22023', 'receive of zero is rejected');
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'receive', 1, 37, '   ', 'k-noreason')$$,
  '22023', 'blank reason is rejected');

-- ------------------------------------------------------------ stale approval
select t.ok(inventory.confirm_change(:tA, :milk, 'receive', 20, 37, 'delivery', 'k-big')->>'status' = 'pending_approval',
            'staff receive of 20 waits for a manager');
select t.ok(inventory.confirm_change(:tA, :milk, 'deduct', 1, 37, 'spill', 'k-spill')->>'status' = 'recorded',
            'another small change lands meanwhile');
select t.as_user(:mgrA);
select t.throws(format('select inventory.decide_approval(%L, true, %L)',
  (select id from inventory.approval_requests where idempotency_key = 'k-big'), 'ok'),
  '40001', 'approval rejected because stock moved after the request');
select t.ok(inventory.decide_approval((select id from inventory.approval_requests where idempotency_key = 'k-big'), false, 'recount first')->>'status' = 'rejected',
            'manager can still reject the stale request');

-- ------------------------------------------------------------ manager self-approval and two-person rule
select t.ok((select (r->>'status') = 'recorded' from inventory.confirm_change(:tA, :cups, 'set_on_hand', 50, 0, 'opening count', 'k-cups') r),
            'manager over threshold with two-person rule off records directly');
select t.ok((select approved_by = :mgrA::uuid from inventory.inventory_movements where idempotency_key = 'k-cups'),
            'and is recorded as the approver');

reset role;
update inventory.approval_policies set two_person_rule = true where tenant_id = :tA;
set role authenticated;
select t.as_user(:mgrA);
select t.ok(inventory.confirm_change(:tA, :cups, 'receive', 30, 50, 'delivery', 'k-cups2')->>'status' = 'pending_approval',
            'two-person rule on: manager change over threshold waits');
select t.throws(format('select inventory.decide_approval(%L, true, %L)',
  (select id from inventory.approval_requests where idempotency_key = 'k-cups2'), 'ok'),
  '42501', 'same manager cannot approve own request');
select t.as_user(:mgrA2);
select t.ok(inventory.decide_approval((select id from inventory.approval_requests where idempotency_key = 'k-cups2'), true, 'checked invoice')->>'status' = 'approved',
            'a different manager can');
reset role;
update inventory.approval_policies set two_person_rule = false where tenant_id = :tA;
set role authenticated;

-- ------------------------------------------------------------ reversal
select t.as_user(:staffA);
select t.throws(format('select inventory.reverse_movement(%L, %L, %L)',
  (select id from inventory.inventory_movements where idempotency_key = 'k-spill'), 'wrong item', 'k-rev0'),
  '42501', 'staff cannot reverse');
select t.as_user(:mgrA);
select t.ok((inventory.reverse_movement((select id from inventory.inventory_movements where idempotency_key = 'k-spill'), 'wrong item', 'k-rev1')->>'new_quantity')::int = 37,
            'manager reverses the spill: back to 37');
select t.ok((select delta = 1 and reversal_of_movement_id is not null from inventory.inventory_movements where idempotency_key = 'k-rev1'),
            'reversal is a new row with the opposite delta');
select t.throws(format('select inventory.reverse_movement(%L, %L, %L)',
  (select id from inventory.inventory_movements where idempotency_key = 'k-spill'), 'again', 'k-rev2'),
  '22023', 'cannot reverse twice');

-- ------------------------------------------------------------ tenant isolation
select t.as_user(:staffB);
select t.ok((select count(*) from inventory.products) = 1, 'tenant B sees only its own product');
select t.ok((select count(*) from inventory.inventory_movements) = 0, 'tenant B sees none of A''s movements');
select t.ok((select count(*) from inventory.stock_levels where tenant_id = :tA) = 0, 'tenant B cannot read A''s stock');
select t.ok((select count(*) from inventory.approval_requests) = 0, 'tenant B cannot read A''s requests');
select t.ok((select count(*) from inventory.tenants) = 1, 'tenant B sees only its own tenant row');
select t.ok((select count(*) from inventory.memberships) = 1, 'tenant B cannot list A''s people');
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'deduct', 1, 37, 'x', 'k-cross')$$,
  '42501', 'tenant B cannot change A''s stock');
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-00000000c001', 'deduct', 1, 37, 'x', 'k-cross2')$$,
  'P0002', 'tenant B cannot reach A''s product through its own tenant id');

-- ------------------------------------------------------------ catalog writes
select t.as_user(:staffA);
select t.throws($$insert into inventory.products (tenant_id, location_id, name, sku) values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000aa01', 'Spoons', 'SP-1')$$,
  '42501', 'staff cannot add products');
select t.as_user(:mgrA);
insert into inventory.products (tenant_id, location_id, name, sku) values (:tA, :locA, 'Spoons', 'SP-1');
select t.ok(true, 'manager can add a product to own business');
select t.throws($$insert into inventory.products (tenant_id, location_id, name, sku) values ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-00000000bb01', 'Spoons', 'SP-1')$$,
  '42501', 'manager cannot add a product to another business');
select t.throws($$insert into inventory.products (tenant_id, location_id, name, sku) values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000aa01', 'Spoons again', 'sp-1')$$,
  '23505', 'SKU is unique per business, case-insensitive');

-- ------------------------------------------------------------ nobody writes records directly
select t.throws($$insert into inventory.inventory_movements (tenant_id, product_id, location_id, operation, quantity, previous_quantity, new_quantity, delta, reason, source, confirmed_by, idempotency_key)
  values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', '00000000-0000-0000-0000-00000000aa01', 'set_on_hand', 999, 37, 999, 962, 'x', 'manual', '00000000-0000-0000-0000-000000000a02', 'k-direct')$$,
  '42501', 'manager cannot insert a movement directly');
select t.throws($$update inventory.stock_levels set on_hand = 999$$, '42501', 'manager cannot edit stock directly');
select t.throws($$delete from inventory.inventory_movements$$, '42501', 'manager cannot delete movements');
select t.throws($$update inventory.inventory_movements set new_quantity = 0$$, '42501', 'manager cannot edit movements');
select t.throws($$insert into inventory.audit_log (tenant_id, event_type, payload, seq, prev_hash, row_hash) values ('00000000-0000-0000-0000-0000000000a1', 'fake', '{}', 0, '', '')$$,
  '42501', 'manager cannot write audit rows');
select t.throws($$select inventory._apply_movement('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'set_on_hand', 999, 37, 999, 'x', 'manual', '00000000-0000-0000-0000-000000000a02', null, null, null, null, 'k-internal')$$,
  '42501', 'internal write function is not callable');

-- No session at all (e.g. a server call with no signed-in user).
select t.no_user();
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'deduct', 1, 37, 'x', 'k-nouser')$$,
  '42501', 'no signed-in person, no change');
reset role;

-- ------------------------------------------------------------ the AI worker (N1)
set role count_assist;
select t.as_user(:mgrA);  -- even with a forged session claim
insert into inventory.suggestions (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version)
  values (:tA, :milk, 35, 0.82, 'vision-primary@pinned-test', 'count-v0');
select t.ok(true, 'count_assist can write a suggestion');
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'set_on_hand', 35, 37, 'ai', 'k-ai')$$,
  '42501', 'count_assist cannot call the write API, even claiming to be a manager');
select t.throws($$insert into inventory.inventory_movements (tenant_id, product_id, location_id, operation, quantity, previous_quantity, new_quantity, delta, reason, source, confirmed_by, idempotency_key)
  values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', '00000000-0000-0000-0000-00000000aa01', 'set_on_hand', 35, 37, 35, -2, 'ai', 'ai_assisted', '00000000-0000-0000-0000-000000000a02', 'k-ai2')$$,
  '42501', 'count_assist cannot insert a movement');
select t.throws($$update inventory.stock_levels set on_hand = 35$$, '42501', 'count_assist cannot touch stock');
select t.throws($$select count(*) from inventory.inventory_movements$$, '42501', 'count_assist cannot read records');
reset role;

set role service_role;
select t.throws($$insert into inventory.inventory_movements (tenant_id, product_id, location_id, operation, quantity, previous_quantity, new_quantity, delta, reason, source, confirmed_by, idempotency_key)
  values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', '00000000-0000-0000-0000-00000000aa01', 'set_on_hand', 1, 37, 1, -36, 'x', 'manual', '00000000-0000-0000-0000-000000000a02', 'k-svc')$$,
  '42501', 'service_role (BYPASSRLS) still cannot insert a movement');
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'deduct', 1, 37, 'x', 'k-svc2')$$,
  '42501', 'service_role cannot call the write API');
reset role;

-- A person confirms the AI suggestion; the edit diff is kept.
set role authenticated;
select t.as_user(:staffA);
select t.ok(inventory.confirm_change(:tA, :milk, 'set_on_hand', 36, 37, 'shelf count', 'k-ai-ok', 'ai_assisted',
              (select id from inventory.suggestions limit 1))->>'status' = 'recorded',
            'staff confirms an AI-assisted count, editing 35 to 36');
select t.ok((select suggested_quantity = 35 and new_quantity = 36 and source = 'ai_assisted'
             from inventory.inventory_movements where idempotency_key = 'k-ai-ok'),
            'movement keeps the AI suggestion next to the human number');
select t.throws($$select inventory.confirm_change('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'set_on_hand', 36, 36, 'x', 'k-ai-bad', 'ai_assisted', null)$$,
  '22023', 'ai_assisted without a suggestion is rejected');
select t.throws(format('select inventory.confirm_change(%L, %L, %L, 36, 80, %L, %L, %L, %L)',
  '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c002', 'set_on_hand', 'x', 'k-ai-wrong', 'ai_assisted',
  (select id from inventory.suggestions limit 1)),
  '22023', 'a suggestion for a different product is rejected');

-- ------------------------------------------------------------ audit
select t.ok((select count(*) from inventory.audit_log) = 0, 'staff cannot read the audit log');
select t.as_user(:mgrA);
select t.ok((select count(*) from inventory.audit_log) > 0, 'manager can read own audit log');
select t.ok((select count(*) from inventory.audit_log where tenant_id = :tB) = 0, 'manager cannot read another business''s audit log');
reset role;

select t.ok(t.chain_ok(:tA), 'audit chain verifies for tenant A');
select t.ok((select count(*) = max(seq) from inventory.audit_log where tenant_id = :tA), 'audit seq is gapless');

select t.throws($$update inventory.inventory_movements set new_quantity = 0$$, 'P0001', 'even the owner cannot edit a movement');
select t.throws($$delete from inventory.audit_log$$, 'P0001', 'even the owner cannot delete audit rows');

-- Tampering is detectable: disable the guard, edit one payload, re-verify.
begin;
alter table inventory.audit_log disable trigger audit_append_only;
update inventory.audit_log set payload = payload || '{"quantity": 999}' where tenant_id = :tA and seq = 2;
select t.ok(not t.chain_ok(:tA), 'an edited audit row breaks the chain');
rollback;
select t.ok(t.chain_ok(:tA), 'chain verifies again after rollback');

\o
\echo 'ALL TESTS PASSED'
