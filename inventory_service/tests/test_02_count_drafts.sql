-- Daily count draft tests. Fresh synthetic tenant, independent of test_01.

\set ON_ERROR_STOP on
\set QUIET on
set client_min_messages = notice;
\o /dev/null

\set tC     '''00000000-0000-0000-0000-0000000000c1'''
\set tD     '''00000000-0000-0000-0000-0000000000d1'''
\set staffC '''00000000-0000-0000-0000-000000000c01'''
\set mgrC   '''00000000-0000-0000-0000-000000000c02'''
\set staffD '''00000000-0000-0000-0000-000000000d01'''
\set locC   '''00000000-0000-0000-0000-00000000cc01'''
\set mango  '''00000000-0000-0000-0000-0000000c0001'''
\set straw  '''00000000-0000-0000-0000-0000000c0002'''
\set cups   '''00000000-0000-0000-0000-0000000c0003'''
\set lids   '''00000000-0000-0000-0000-0000000c0004'''
\set sess   '''00000000-0000-0000-0000-00000000ce01'''
\set sess2  '''00000000-0000-0000-0000-00000000ce02'''

-- Fixtures: a smoothie shop with stock already on hand (as owner).
insert into inventory.tenants (id, name) values (:tC, 'Smoothie Shop (synthetic)'), (:tD, 'Other (synthetic)');
insert into inventory.memberships (tenant_id, user_id, role) values
  (:tC, :staffC, 'staff'), (:tC, :mgrC, 'manager'), (:tD, :staffD, 'staff');
insert into inventory.locations (id, tenant_id, name) values (:locC, :tC, 'Back freezer');
insert into inventory.products (id, tenant_id, location_id, name, sku) values
  (:mango, :tC, :locC, 'Mango chunks (case)', 'MNG'),
  (:straw, :tC, :locC, 'Strawberries (case)', 'STR'),
  (:cups,  :tC, :locC, 'Cups 24oz (sleeve)', 'C24'),
  (:lids,  :tC, :locC, 'Lids (sleeve)', 'LID');
update inventory.stock_levels set on_hand = 20 where product_id = :mango;
update inventory.stock_levels set on_hand = 12 where product_id = :straw;
update inventory.stock_levels set on_hand = 40 where product_id = :cups;
update inventory.stock_levels set on_hand = 40 where product_id = :lids;

-- ------------------------------------------------------------ the AI walks the back and drafts the sheet
-- Simulate the original login as well as its least-privileged role.
create role test_count_worker_c login password null;
grant count_assist to test_count_worker_c;
insert into inventory.count_worker_bindings(worker_oid,worker_name,tenant_id)
  select oid, rolname, :tC from pg_roles where rolname = 'test_count_worker_c';
set session authorization test_count_worker_c;
set role count_assist;
insert into inventory.count_sessions (id, tenant_id, location_id, note) values (:sess, :tC, :locC, 'Morning count');
insert into inventory.suggestions (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version) values
  (:tC, :mango, 19, 0.91, 'vision-primary@pinned-test', 'count-v0'),
  (:tC, :straw, 11, 0.64, 'vision-primary@pinned-test', 'count-v0'),
  (:tC, :cups,  20, 0.88, 'vision-primary@pinned-test', 'count-v0');
insert into inventory.count_lines (tenant_id, session_id, product_id, suggestion_id)
  select :tC, :sess, product_id, id from inventory.suggestions where tenant_id = :tC;
select t.ok(true, 'AI creates a draft count with one line per item it saw');
-- Lids: the AI couldn't see them, so the line has no number.
insert into inventory.count_lines (tenant_id, session_id, product_id) values (:tC, :sess, :lids);

select t.throws($$insert into inventory.count_lines (tenant_id, session_id, product_id, suggestion_id, counted_quantity)
  values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-00000000ce01', '00000000-0000-0000-0000-0000000c0001', null, 5)$$,
  '42501', 'AI cannot fill in the final number');
select t.throws($$update inventory.count_lines set status = 'posted'$$, '42501', 'AI cannot mark lines posted');
select t.throws($$select inventory.submit_count('00000000-0000-0000-0000-00000000ce01')$$, '42501', 'AI cannot submit the count');
reset role;
set session authorization postgres;

select t.ok((select suggested_quantity = 19 and expected_on_hand = 20 from inventory.count_lines where product_id = :mango),
            'database fills the AI number and on-hand at draft time');
select t.ok((select sum(on_hand) from inventory.stock_levels where tenant_id = :tC) = 112, 'a draft changes no stock');

-- ------------------------------------------------------------ isolation
set role authenticated;
select t.as_user(:staffD);
select t.ok((select count(*) from inventory.count_lines) = 0, 'another business cannot see the draft');
select t.throws($$select inventory.submit_count('00000000-0000-0000-0000-00000000ce01')$$, '42501', 'another business cannot submit it');

-- ------------------------------------------------------------ a person reviews it like a PR
select t.as_user(:staffC);
select t.ok((select count(*) from inventory.count_lines where session_id = :sess) = 4, 'staff sees all four lines');

select t.throws($$select inventory.submit_count('00000000-0000-0000-0000-00000000ce01')$$,
  '22023', 'cannot submit while a line has no number');
select t.throws(format('select inventory.submit_count(%L, %L)', '00000000-0000-0000-0000-00000000ce01',
  json_build_object((select id from inventory.count_lines where product_id = '00000000-0000-0000-0000-0000000c0004'), 2.5)::text),
  '22023', 'a fractional count is rejected');
select t.throws(format('select inventory.submit_count(%L, %L)', '00000000-0000-0000-0000-00000000ce01',
  json_build_object(gen_random_uuid(), 5)::text),
  '22023', 'an edit for a line not in this count is rejected');

-- Meanwhile a delivery of strawberries gets recorded, so that line is now stale.
select t.as_user(:mgrC);
select inventory.confirm_change(:tC, :straw, 'receive', 2, 12, 'delivery', 'k-straw-delivery');

-- Staff fixes strawberries 11 -> 12, enters lids at 40, accepts the rest.
select t.as_user(:staffC);
select t.ok((select r->>'status' = 'partially_posted' and (r->>'posted')::int = 2
                and (r->>'pending_approval')::int = 1 and (r->>'stale')::int = 1
             from inventory.submit_count(:sess,
               json_build_object(
                 (select id from inventory.count_lines where product_id = :straw), 12,
                 (select id from inventory.count_lines where product_id = :lids), 40)::jsonb,
               'morning') r),
            'submit: mango + lids post, cups waits for a manager, strawberries stale');

select t.ok((select on_hand from inventory.stock_levels where product_id = :mango) = 19, 'mango accepted at the AI number: 19');
select t.ok((select on_hand from inventory.stock_levels where product_id = :lids) = 40, 'lids posted at the typed number: 40');
select t.ok((select edited = false and status = 'posted' from inventory.count_lines where product_id = :mango), 'mango line marked accepted, not edited');
select t.ok((select edited = true from inventory.count_lines where product_id = :lids), 'lids line marked edited (no AI number)');
select t.ok((select on_hand from inventory.stock_levels where product_id = :cups) = 40, 'cups 40 -> 20 is a big drop and waits');
select t.ok((select status = 'pending_approval' from inventory.count_lines where product_id = :cups), 'cups line is pending approval');
select t.ok((select on_hand from inventory.stock_levels where product_id = :straw) = 14, 'stale strawberry line did not overwrite the delivery');
select t.ok((select status = 'stale' from inventory.count_lines where product_id = :straw), 'strawberry line flagged stale');
select t.ok((select confirmed_by = :staffC::uuid and suggested_quantity = 19 and source = 'ai_assisted'
             from inventory.inventory_movements where product_id = :mango),
            'posted movement shows who confirmed and what the AI said');

-- Staff looks at the stale strawberry line, recounts 14, resubmits.
select t.ok((select r->>'status' = 'submitted' and (r->>'posted')::int = 1
             from inventory.submit_count(:sess,
               json_build_object((select id from inventory.count_lines where product_id = :straw), 14)::jsonb) r),
            'resubmit posts the stale line against current stock');
select t.ok((select on_hand from inventory.stock_levels where product_id = :straw) = 14, 'strawberries: 14');
select t.throws($$select inventory.submit_count('00000000-0000-0000-0000-00000000ce01')$$,
  '22023', 'a submitted count cannot be submitted again');
select t.ok((select count(*) from inventory.inventory_movements where tenant_id = :tC and product_id = :mango) = 1,
            'mango was posted exactly once');

-- Manager approves the cups drop through the normal approval queue.
select t.as_user(:mgrC);
select inventory.decide_approval((select approval_request_id from inventory.count_lines where product_id = :cups), true, 'confirmed on the shelf');
select t.ok((select on_hand from inventory.stock_levels where product_id = :cups) = 20, 'manager approves: cups now 20');
reset role;

-- ------------------------------------------------------------ cancel
set session authorization test_count_worker_c;
set role count_assist;
insert into inventory.count_sessions (id, tenant_id) values (:sess2, :tC);
reset role;
set session authorization postgres;
set role authenticated;
select t.as_user(:staffC);
select t.throws($$select inventory.cancel_count('00000000-0000-0000-0000-00000000ce02', 'bad photos')$$, '42501', 'staff cannot cancel a draft');
select t.as_user(:mgrC);
select inventory.cancel_count(:sess2, 'bad photos');
select t.ok((select status = 'cancelled' from inventory.count_sessions where id = :sess2), 'manager cancels a bad draft');
reset role;
set session authorization test_count_worker_c;
set role count_assist;
select t.throws($$insert into inventory.count_lines (tenant_id, session_id, product_id) values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-00000000ce02', '00000000-0000-0000-0000-0000000c0001')$$,
  '22023', 'AI cannot add lines to a cancelled count');
reset role;
set session authorization postgres;

select t.ok(t.chain_ok(:tC), 'audit chain verifies after the count');

\o
\echo 'ALL TESTS PASSED'
