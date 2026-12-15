-- Synthetic teaching releases only. No tenant content or held-out evaluations.
create table bot_preview.learning_releases (
  digest text primary key check (digest ~ '^[a-f0-9]{64}$'),
  payload text not null,
  created_at timestamptz not null default now(),
  check (digest = encode(sha256(convert_to(payload,'UTF8')),'hex')),
  check ((jsonb_typeof(payload::jsonb->'lessons') = 'array' and
          jsonb_typeof(payload::jsonb->'questions') = 'array' and
          jsonb_typeof(payload::jsonb->'counter') = 'array') is true)
);
alter table bot_preview.learning_releases enable row level security;
revoke all on bot_preview.learning_releases from public,anon,authenticated,service_role;
