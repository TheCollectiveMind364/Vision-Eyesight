-- Synthetic only. Session authorization stands in for distinct DB logins.
-- No network, service keys or tenant identifiers supplied by the bot.
begin;
insert into inventory.tenants(id,name) values
 ('10000000-0000-0000-0000-000000000001','Synthetic one'),
 ('10000000-0000-0000-0000-000000000002','Synthetic two');
insert into inventory.locations(id,tenant_id,name) values
 ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','Shelf'),
 ('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000002','Shelf');
insert into inventory.products(id,tenant_id,location_id,name,sku,barcode) values
 ('30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','Blue','SKU-708','708'),
 ('30000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000002','Green','SKU-708','708');
insert into inventory.suggestions(tenant_id,product_id,suggested_quantity,confidence,model_ref,prompt_version) values
 ('10000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001',12,0.9,'synthetic','test'),
 ('10000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000002',37,0.9,'synthetic','test');
insert into inventory.count_sessions(id,tenant_id) values
 ('40000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001'),
 ('40000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000002');

set role count_assist;
select t.ok(not exists(select id from inventory.products), 'unbound role sees no products');
select t.ok(not exists(select id from inventory.suggestions), 'unbound role sees no suggestions');
select t.throws($$insert into inventory.count_sessions(tenant_id) values ('10000000-0000-0000-0000-000000000001')$$,
 '42501','unbound role cannot open a draft');
reset role;

create role synthetic_worker_one login password null;
create role synthetic_worker_two login password null;
grant count_assist to synthetic_worker_one, synthetic_worker_two;
insert into inventory.count_worker_bindings(worker_oid,worker_name,tenant_id)
  select oid,rolname,'10000000-0000-0000-0000-000000000001' from pg_roles where rolname='synthetic_worker_one'
  union all
  select oid,rolname,'10000000-0000-0000-0000-000000000002'::uuid from pg_roles where rolname='synthetic_worker_two';
select t.throws($$insert into inventory.count_worker_bindings(worker_oid,worker_name,tenant_id)
  select oid,rolname,'10000000-0000-0000-0000-000000000002' from pg_roles where rolname='synthetic_worker_one'$$,
 '23505','a login cannot be bound twice');

-- Same barcodes and names across companies must never be a join key.
set session authorization synthetic_worker_one;
select t.ok((select count(tenant_id)=1 from inventory.count_worker_bindings), 'worker sees only own binding');
select t.ok((select array_agg(name) = array['Blue'] from inventory.products where barcode='708'), 'inherited worker reads own product only');
select t.ok((select array_agg(suggested_quantity) = array[12] from inventory.suggestions), 'worker reads only own suggestions');
select t.throws($$update inventory.count_worker_bindings set tenant_id='10000000-0000-0000-0000-000000000002'$$,
 '42501','cannot change worker binding');
select t.throws($$insert into inventory.count_lines(tenant_id,session_id,product_id) values
 ('10000000-0000-0000-0000-000000000002','40000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000002')$$,
 '42501','inherited role blocked on foreign draft');

set role count_assist;
select set_config('app.tenant_id','10000000-0000-0000-0000-000000000002',true);
select set_config('request.jwt.claims','{"tenant_id":"10000000-0000-0000-0000-000000000002"}',true);
select t.ok(inventory.count_worker_tenant()='10000000-0000-0000-0000-000000000001','claims and SET ROLE cannot change company');
select t.ok(not exists(select id from inventory.products where tenant_id='10000000-0000-0000-0000-000000000002'),
 'explicit foreign company sees no products');
select t.ok(not exists(select id from inventory.suggestions where tenant_id='10000000-0000-0000-0000-000000000002'),
 'explicit foreign company sees no suggestions');
select t.throws($$insert into inventory.suggestions(tenant_id,product_id,suggested_quantity,confidence,model_ref,prompt_version) values
 ('10000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000002',50,0.9,'synthetic','test')$$,
 '42501','worker cannot suggest in another company');
select t.throws($$insert into inventory.count_sessions(tenant_id) values ('10000000-0000-0000-0000-000000000002')$$,
 '42501','worker cannot start another company draft');
select t.throws($$insert into inventory.count_lines(tenant_id,session_id,product_id) values
 ('10000000-0000-0000-0000-000000000002','40000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000002')$$,
 '42501','worker cannot add another company line');
select t.throws($$insert into inventory.count_lines(tenant_id,session_id,product_id) values
 ('10000000-0000-0000-0000-000000000002','40000000-0000-0000-0000-000000000009','30000000-0000-0000-0000-000000000002')$$,
 '42501','reject foreign line before revealing whether a draft exists');
insert into inventory.count_lines(tenant_id,session_id,product_id)
  values ('10000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001');

set session authorization synthetic_worker_two;
set role count_assist;
select t.ok((select array_agg(name)=array['Green'] from inventory.products), 'second worker sees only own product');
select t.ok((select array_agg(suggested_quantity)=array[37] from inventory.suggestions), 'second worker sees only own suggestions');
select t.throws($$insert into inventory.count_sessions(tenant_id) values ('10000000-0000-0000-0000-000000000001')$$,
 '42501','reverse direction denied');
set session authorization postgres;
select t.ok((select count(*)=1 from inventory.count_lines where session_id='40000000-0000-0000-0000-000000000001'),
 'own draft line created');
select t.ok(not exists(select 1 from inventory.count_lines where session_id='40000000-0000-0000-0000-000000000002'),
 'foreign draft unchanged');

delete from inventory.count_worker_bindings where worker_name='synthetic_worker_one';
alter role synthetic_worker_two rename to synthetic_worker_renamed;
set session authorization synthetic_worker_one;
select t.ok(not exists(select id from inventory.products), 'revoked access denies reads');
select t.throws($$insert into inventory.count_sessions(tenant_id) values ('10000000-0000-0000-0000-000000000001')$$,
 '42501','revoked access denies writes');
set session authorization synthetic_worker_renamed;
select t.ok(not exists(select id from inventory.products), 'renamed login cannot use stale binding');
set session authorization postgres;
rollback;
