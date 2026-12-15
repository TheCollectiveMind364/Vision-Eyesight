-- Reproducible model reference only. No credentials, weights or inference URL.
create table bot_preview.model_profiles (
  sha256 text primary key check (sha256 ~ '^[0-9a-f]{64}$'),
  model text not null,
  bytes bigint not null check (bytes > 0),
  registry_manifest text not null,
  validator_revision text not null check (validator_revision ~ '^[0-9a-f]{40}$'),
  learning_digest text not null references bot_preview.learning_releases(digest)
);
alter table bot_preview.model_profiles enable row level security;
revoke all on bot_preview.model_profiles from public,anon,authenticated,service_role;
insert into bot_preview.model_profiles values (
  '5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6',
  'qwen2.5:3b',1929903008,
  'https://registry.ollama.ai/v2/library/qwen2.5/manifests/3b',
  'aab04605777c3e5795e16cd72f3004b32a62a1dd',
  '5d707607d93e156a5359139ea890c0ebaa92e61784294483fb9f8ea99de84939'
);
