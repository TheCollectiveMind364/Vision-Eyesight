-- Shared test helpers. Loaded before the test files.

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

