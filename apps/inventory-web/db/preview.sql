-- New isolated staging database only, after inventory_service 0001 and 0002.
begin;
create schema bot_preview;
revoke all on schema bot_preview from public,anon;
grant usage on schema bot_preview to authenticated;

create view bot_preview.shops with (security_invoker=true, security_barrier=true) as
select t.id, t.name, m.role::text as role
from inventory.tenants t join inventory.memberships m on t.id=m.tenant_id
where m.user_id=auth.uid() and m.active;

create view bot_preview.counts with (security_invoker=true, security_barrier=true) as
select p.tenant_id,p.location_id,p.id,p.name,p.sku,p.barcode,s.on_hand,s.updated_at
from inventory.products p
join bot_preview.shops a on a.id=p.tenant_id
left join inventory.stock_levels s on s.tenant_id=p.tenant_id and s.product_id=p.id;

revoke all on bot_preview.shops,bot_preview.counts from public,anon,authenticated;
grant select on bot_preview.shops,bot_preview.counts to authenticated;
-- Only these read-only views need to be visible via the default Data API.
create view public.bot_shops with (security_invoker=true, security_barrier=true)
as select id,name,role from bot_preview.shops;
create view public.bot_counts with (security_invoker=true, security_barrier=true)
as select tenant_id,location_id,id,name,sku,barcode,on_hand,updated_at from bot_preview.counts;
revoke all on public.bot_shops,public.bot_counts from public,anon,authenticated,service_role;
grant select on public.bot_shops,public.bot_counts to authenticated;
commit;
