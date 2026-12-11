# Supabase Auth implementation — INV-12

## Current branch milestone

This branch adds native authentication transport and secure session persistence primitives to both mobile clients.

- Password sign-in uses Supabase Auth's password-token endpoint.
- Refresh uses the refresh-token grant; the app stores access and refresh tokens only in platform secure storage.
- Sign-out calls the Supabase logout endpoint.
- Membership lookup requests active rows from `inventory.memberships` using the user's access token and the `inventory` PostgREST profile.
- The client does not send a user ID or role to determine membership. PostgreSQL RLS evaluates the authenticated subject.
- Android stores the serialized session encrypted with AES-GCM using a non-exportable Android Keystore key.
- iOS stores the serialized session in Keychain with `WhenUnlockedThisDeviceOnly` accessibility.
- Passwords are never stored.

## Not yet enabled

This is the authentication foundation, not the completed user-facing sign-in workflow. App screens still use local inventory persistence; no cross-device sync is active. The next code step is to connect the auth state to the Inventory screens, require an explicit business selection for multiple memberships, and route inventory reads/writes through the approved database functions and views.

## Live-project release gate

Before enabling tenant inventory access, an authorized maintainer must verify in the provisioned Supabase project that migrations `0001_tenant_core.sql` and `0002_count_drafts.sql` are applied, the `inventory` schema is exposed through the API, and grants/RLS policies match the repository. Passing the repository's synthetic Postgres tests is not proof of live deployment.

No service-role key, database password, or private credential belongs in either app. Missing public configuration must fail closed.
