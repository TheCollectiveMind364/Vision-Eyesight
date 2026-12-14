-- Fictional records for a fresh, isolated database only.
insert into inventory.tenants (id, name) values
('10000000-0000-0000-0000-000000000001', 'North practice'),
('10000000-0000-0000-0000-000000000002', 'South practice');
insert into inventory.memberships (tenant_id, user_id, role) values
('10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'manager'),
('10000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 'manager');
insert into inventory.locations (tenant_id, id, name) values
('10000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', 'North shelf'),
('10000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', 'South shelf');
insert into inventory.products (tenant_id, location_id, id, name, sku, barcode) values
('10000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000001', 'Demo bottle', 'A7', '007'),
('10000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', '40000000-0000-0000-0000-000000000002', 'Demo bottle', 'A7', '007');
set role authenticated;
set request.jwt.claim.sub = '20000000-0000-0000-0000-000000000001';
select inventory.confirm_change('10000000-0000-0000-0000-000000000001',
  '40000000-0000-0000-0000-000000000001', 'set_on_hand', 14, 0, 'Practice opening count', 'north-opening');
set request.jwt.claim.sub = '20000000-0000-0000-0000-000000000002';
select inventory.confirm_change('10000000-0000-0000-0000-000000000002',
  '40000000-0000-0000-0000-000000000002', 'set_on_hand', 7, 0, 'Practice opening count', 'south-opening');
reset role;
reset request.jwt.claim.sub;
