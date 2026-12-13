-- Cross-tenant negative test for the count_assist tenant-scoping proposal.
--
-- PROPOSAL VERIFICATION ONLY. Not part of inventory_service/tests/run_tests.sh
-- (that script runs tests/test_*.sql only). Do not rename this file into
-- tests/test_*.sql until the proposed migration is approved and applied in
-- the same change: without that migration these checks fail, because today's
-- policies allow every tenant.
--
-- Do not point this at a live or remote database. Throwaway Postgres only.
-- The Supabase shim below is a local stand-in. Never apply the shim to a
-- hosted Supabase project.
--
-- From the repository root, against an EMPTY local database:
--
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/supabase_shim.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/0001_tenant_core.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/0002_count_drafts.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/helpers.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/proposed/0003_count_assist_tenant_scope.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/proposed/count_assist_cross_tenant_negative.sql
--
-- psql autocommit would drop a transaction-local setting after each
-- statement, so this script sets request.jwt.claims for the session. That
-- simulates the claim a gateway would install for one job. It does not
-- prove the worker cannot forge the setting on a direct SQL connection.
-- PostgREST sets the same GUC for a single request from a verified JWT
-- and does not expose set_config to the HTTP client.

\set ON_ERROR_STOP on
\set QUIET on
set client_min_messages = notice;
\o /dev/null

\set tA     '''00000000-0000-0000-0000-0000000000e1'''
\set tB     '''00000000-0000-0000-0000-0000000000f1'''
\set tOther '''00000000-0000-0000-0000-000000000099'''
\set staffA '''00000000-0000-0000-0000-000000000e01'''
\set locA   '''00000000-0000-0000-0000-00000000ee01'''
\set locB   '''00000000-0000-0000-0000-00000000ff01'''
\set prodA  '''00000000-0000-0000-0000-0000000e0001'''
\set prodB  '''00000000-0000-0000-0000-0000000f0001'''
\set sessA  '''00000000-0000-0000-0000-00000000ee11'''
\set sessB  '''00000000-0000-0000-0000-00000000ff11'''
\set suggB  '''00000000-0000-0000-0000-00000000f0b1'''

-- Fixtures as the superuser (bypasses FORCE RLS). Synthetic names only.
insert into inventory.tenants (id, name) values
  (:tA, 'Synthetic Shop A'), (:tB, 'Synthetic Shop B');
insert into inventory.memberships (tenant_id, user_id, role) values
  (:tA, :staffA, 'staff');
insert into inventory.locations (id, tenant_id, name) values
  (:locA, :tA, 'Shop A freezer'), (:locB, :tB, 'Shop B freezer');
insert into inventory.products (id, tenant_id, location_id, name, sku) values
  (:prodA, :tA, :locA, 'Tenant A milk (synthetic)', 'A-MILK'),
  (:prodB, :tB, :locB, 'Tenant B syrup (synthetic)', 'B-SYR');
update inventory.stock_levels set on_hand = 7 where product_id = :prodA;

-- Tenant B already has a suggestion and a draft, written by the table owner,
-- so the negative cases fail the policy rather than a missing foreign key.
insert into inventory.suggestions (id, tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version)
  values (:suggB, :tB, :prodB, 4, 0.50, 'vision-primary@pinned-test', 'count-v0');
insert into inventory.count_sessions (id, tenant_id, location_id, note)
  values (:sessB, :tB, :locB, 'Shop B draft');

-- ------------------------------------------------------------ no claim: fail closed
set role count_assist;
select set_config('request.jwt.claims', '', false);
select t.ok(inventory.count_assist_tenant() is null, 'missing claim resolves to null');
select t.ok((select count(*) from inventory.products) = 0, 'missing claim sees no products');
select t.ok((select count(*) from inventory.suggestions) = 0, 'missing claim sees no suggestions');
select t.throws($$insert into inventory.suggestions (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version)
  values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000e0001', 6, 0.80, 'vision-primary@pinned-test', 'count-v0')$$,
  '42501', 'missing claim cannot insert a suggestion');
select t.throws($$insert into inventory.count_sessions (id, tenant_id, location_id, note)
  values ('00000000-0000-0000-0000-00000000ee11', '00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-00000000ee01', 'no claim')$$,
  '42501', 'missing claim cannot insert a count session');

select set_config('request.jwt.claims', 'not-json', false);
select t.ok(inventory.count_assist_tenant() is null, 'malformed claims fail closed');
select t.ok((select count(*) from inventory.products) = 0, 'malformed claims see no products');

select set_config('request.jwt.claims', '{"role":"count_assist","tenant_id":"nope"}', false);
select t.ok(inventory.count_assist_tenant() is null, 'non-uuid tenant claim fails closed');
select t.throws($$insert into inventory.suggestions (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version)
  values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000e0001', 6, 0.80, 'vision-primary@pinned-test', 'count-v0')$$,
  '42501', 'non-uuid tenant claim cannot insert a suggestion');

-- A well-formed claim for a tenant that has no catalog still sees nothing,
-- and cannot write another tenant's row.
select set_config('request.jwt.claims', '{"role":"count_assist","tenant_id":"00000000-0000-0000-0000-000000000099"}', false);
select t.ok(inventory.count_assist_tenant() = '00000000-0000-0000-0000-000000000099'::uuid,
            'unknown-tenant claim resolves to that uuid');
select t.ok((select count(*) from inventory.products) = 0, 'unknown-tenant claim sees no products');
select t.throws($$insert into inventory.suggestions (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version)
  values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000e0001', 6, 0.80, 'vision-primary@pinned-test', 'count-v0')$$,
  '42501', 'claim for another tenant cannot insert into tenant A');

-- ------------------------------------------------------------ claim tenant A
select set_config('request.jwt.claims', json_build_object('role', 'count_assist', 'tenant_id', :tA)::text, false);
select t.ok(inventory.count_assist_tenant() = :tA::uuid, 'claim A resolves to tenant A');
select t.ok((select count(*) from inventory.products) = 1, 'claim A sees one product');
select t.ok((select name from inventory.products) = 'Tenant A milk (synthetic)', 'claim A sees tenant A milk');
select t.ok((select count(*) from inventory.products where id = :prodB) = 0, 'claim A cannot read tenant B product by id');
select t.ok((select count(*) from inventory.suggestions) = 0, 'claim A cannot read tenant B suggestion');

insert into inventory.suggestions (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version)
  values (:tA, :prodA, 6, 0.80, 'vision-primary@pinned-test', 'count-v0');
select t.ok((select suggested_quantity from inventory.suggestions) = 6, 'claim A can read the suggestion it just wrote');
select t.throws($$select evidence from inventory.suggestions$$, '42501', 'claim A still cannot read suggestion columns it was not granted');

select t.throws($$insert into inventory.suggestions (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000f0001', 9, 0.80, 'vision-primary@pinned-test', 'count-v0')$$,
  '42501', 'claim A cannot insert a suggestion into tenant B');
select t.throws($$insert into inventory.suggestions (tenant_id, product_id, suggested_quantity, confidence, model_ref, prompt_version)
  values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000f0001', 9, 0.80, 'vision-primary@pinned-test', 'count-v0')$$,
  '23503', 'composite product foreign key still rejects a tenant A suggestion for a tenant B product');

-- Fresh id and a location that already belongs to tenant B, so a foreign-key
-- miss cannot be what rejects the row. The policy has to reject it.
select t.throws($$insert into inventory.count_sessions (id, tenant_id, location_id, note)
  values ('00000000-0000-0000-0000-00000000ff12', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000ff01', 'cross tenant')$$,
  '42501', 'claim A cannot open a draft in tenant B');

insert into inventory.count_sessions (id, tenant_id, location_id, note)
  values (:sessA, :tA, :locA, 'Shop A draft');
select t.ok(true, 'claim A can open a draft in tenant A');
insert into inventory.count_lines (tenant_id, session_id, product_id, suggestion_id)
  select :tA, :sessA, :prodA, id from inventory.suggestions where product_id = :prodA;
select t.ok(true, 'claim A can add a line in tenant A');

select t.throws($$insert into inventory.count_lines (tenant_id, session_id, product_id, suggestion_id)
  values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000ff11', '00000000-0000-0000-0000-0000000f0001', '00000000-0000-0000-0000-00000000f0b1')$$,
  '42501', 'claim A cannot insert a count line into tenant B');
-- init_count_line is BEFORE INSERT. It copies on-hand for (tenant, product)
-- and, when that stock row does not exist, leaves expected_on_hand null.
-- The not-null constraint rejects the row (23502) before the composite
-- foreign key's 23503. The suggestion insert above is the case that
-- returns the foreign-key SQLSTATE. Either way the mixed line is not stored.
select t.throws($$insert into inventory.count_lines (tenant_id, session_id, product_id)
  values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-00000000ee11', '00000000-0000-0000-0000-0000000f0001')$$,
  '23502', 'a tenant A line for a tenant B product is rejected and not stored');

select t.throws($$select count(*) from inventory.count_sessions$$, '42501', 'count_assist still has no select on count sessions');
select t.throws($$select count(*) from inventory.count_lines$$, '42501', 'count_assist still has no select on count lines');
select t.throws($$select count(*) from inventory.inventory_movements$$, '42501', 'count_assist still cannot read movements');
select t.throws($$select count(*) from inventory.stock_levels$$, '42501', 'count_assist still cannot read stock');

-- ------------------------------------------------------------ switch the job to tenant B
select set_config('request.jwt.claims', json_build_object('role', 'count_assist', 'tenant_id', :tB)::text, false);
select t.ok((select count(*) from inventory.products) = 1, 'claim B sees one product');
select t.ok((select name from inventory.products) = 'Tenant B syrup (synthetic)', 'claim B sees tenant B syrup');
select t.ok((select count(*) from inventory.products where id = :prodA) = 0, 'claim B cannot read tenant A product by id');
select t.ok((select count(*) from inventory.suggestions) = 1, 'claim B sees one suggestion');
select t.ok((select suggested_quantity from inventory.suggestions) = 4, 'claim B sees only tenant B suggestion');
select t.throws($$insert into inventory.count_lines (tenant_id, session_id, product_id)
  values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-00000000ee11', '00000000-0000-0000-0000-0000000e0001')$$,
  '42501', 'claim B cannot insert a line into tenant A');

-- The trigger filled the AI number and the on-hand from tenant A's own rows.
reset role;
select set_config('request.jwt.claims', '', false);
select t.ok((select suggested_quantity = 6 and expected_on_hand = 7 and tenant_id = :tA::uuid
             from inventory.count_lines where session_id = :sessA),
            'tenant A line kept the suggestion quantity and the on-hand captured at draft time');
select t.ok((select count(*) from inventory.count_lines where tenant_id = :tB) = 0,
            'no tenant B line was written by the tenant A job');

-- Human membership policies are unchanged.
set role authenticated;
select t.as_user(:staffA);
select t.ok((select count(*) from inventory.products) = 1, 'staff A still sees one product');
select t.ok((select name from inventory.products) = 'Tenant A milk (synthetic)', 'staff A still sees only tenant A');
select t.ok((select count(*) from inventory.suggestions where tenant_id = :tB) = 0, 'staff A still cannot read tenant B suggestions');
reset role;
select t.no_user();

\o
\echo 'ALL CROSS-TENANT NEGATIVE CHECKS PASSED'
