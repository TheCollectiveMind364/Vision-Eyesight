# Supabase mobile configuration

The Collective Vision Supabase project is provisioned and its dashboard reference is recorded in `docs/supabase_project.md`.

## Public project configuration

- Project URL: `https://jrdsvofrfvivlimaruru.supabase.co`
- Project ref: `jrdsvofrfvivlimaruru`
- Public client key: obtain the project's **anon** or **publishable** key from the Supabase dashboard. Do not copy a service-role key.

The URL and project ref are identifiers, not credentials. The anon/publishable key is designed for client applications, but it does not replace authorization: every inventory table and function must enforce tenant membership and role checks in Postgres with FORCE ROW LEVEL SECURITY.

## Required app configuration names

Use the same logical values in both clients:

| Setting | Purpose | Secret handling |
|---|---|---|
| `SUPABASE_URL` | Project API URL above | Non-secret |
| `SUPABASE_ANON_KEY` | Public anon/publishable client key | Client-visible; inject via build/runtime configuration, not source control |
 
For Android, the app module now exposes `BuildConfig.SUPABASE_URL` and `BuildConfig.SUPABASE_ANON_KEY`. Supply `SUPABASE_ANON_KEY` in untracked `local.properties` (or the CI environment / protected GitHub Actions secret). The project URL is already set in the app configuration. Do not commit `local.properties` or a real key.

For iOS, the app Info.plist reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` from Xcode build settings. The project URL is configured in the target settings; supply the key through an untracked local `.xcconfig` or the `xcodebuild`/CI environment override. The committed default for the key is intentionally empty.

The implementation must fail closed when either value is missing: show a clear configuration error and do not silently switch to a different project or an unauthenticated inventory mode.

## Never put these in a mobile app

- Supabase `service_role` key
- Database password or direct database connection string
- Private signing keys or other privileged backend credentials

## Before enabling inventory sync

An authorized maintainer must verify in the live project that migrations `0001_tenant_core.sql` and `0002_count_drafts.sql` are applied, the `inventory` schema is exposed only as intended, grants and functions are correct, and FORCE RLS policies isolate tenants. Passing local SQL tests does not prove that the live project has this schema or policy state.

Mobile sign-in must use Supabase Auth sessions. The signed-in Auth subject must be the identity evaluated by `auth.uid()`; tenant IDs and roles supplied by the app are never trusted without database membership checks.
