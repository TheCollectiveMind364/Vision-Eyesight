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
 
For Android, supply values through an untracked local properties file for local builds and protected CI variables/secrets for automated builds. Map them to generated BuildConfig fields only after confirming the Android SDK dependency and configuration convention in the implementation PR.

For iOS, supply values through an untracked xcconfig file for local builds and protected CI variables/secrets for automated builds. Do not put real values in the committed project file or Info.plist.

The implementation must fail closed when either value is missing: show a clear configuration error and do not silently switch to a different project or an unauthenticated inventory mode.

## Never put these in a mobile app

- Supabase `service_role` key
- Database password or direct database connection string
- Private signing keys or other privileged backend credentials

## Before enabling inventory sync

An authorized maintainer must verify in the live project that migrations `0001_tenant_core.sql` and `0002_count_drafts.sql` are applied, the `inventory` schema is exposed only as intended, grants and functions are correct, and FORCE RLS policies isolate tenants. Passing local SQL tests does not prove that the live project has this schema or policy state.

Mobile sign-in must use Supabase Auth sessions. The signed-in Auth subject must be the identity evaluated by `auth.uid()`; tenant IDs and roles supplied by the app are never trusted without database membership checks.
