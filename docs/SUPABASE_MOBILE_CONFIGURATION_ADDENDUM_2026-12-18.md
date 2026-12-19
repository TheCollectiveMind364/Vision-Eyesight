# Supabase mobile configuration addendum — 2026-12-18

This addendum supplements (and does not replace) `docs/SUPABASE_MOBILE_CONFIGURATION.md`.

## Verified live project state

- Production project: `The Collective Vision` (`jrdsvofrfvivlimaruru`).
- Project API URL: `https://jrdsvofrfvivlimaruru.supabase.co`.
- Supabase reports the project as `ACTIVE_HEALTHY`.
- Applied migrations: `0001_tenant_core` and `0002_count_drafts`.
- The `inventory` schema contains the tenant, membership, product, stock, approval, movement, audit, and count tables; all listed inventory tables have RLS enabled.
- Mobile code already contains native Supabase Auth and PostgREST adapters on Android and iOS. Android persists sessions using Android Keystore-backed encryption; iOS uses Keychain.

## Key naming transition

The mobile apps retain the internal `SUPABASE_ANON_KEY` configuration name for compatibility with their current native adapters. Build configuration and CI now prefer the modern `SUPABASE_PUBLISHABLE_KEY` input and fall back to the existing `SUPABASE_ANON_KEY` input. This is a compatibility transition, not a service-role credential change.

Set GitHub Actions secret `SUPABASE_PUBLISHABLE_KEY` to the active publishable key from Supabase when ready. Existing `SUPABASE_ANON_KEY` can remain during the transition. Neither key should ever be replaced with a service-role or secret key.

## API exposure check still required

The mobile clients address PostgREST resources in schema `inventory` using `Accept-Profile: inventory`. Confirm that `inventory` is present in **Supabase Dashboard → Project Settings → API → Exposed schemas**. The project connector does not expose this dashboard setting for inspection or modification in this workflow, so it has not been changed here. Do not add broader schemas or alter table grants as a workaround.

## Security findings to resolve before production rollout

Supabase's project checks currently report:
- Leaked-password protection is disabled.
- Six `SECURITY DEFINER` inventory RPCs are executable by the `authenticated` role. The database source includes explicit tenant and role checks for the write paths, and internal helper functions are not granted to clients; nevertheless, review the exposed RPC surface before production customer onboarding.
- Five functions are flagged for mutable search paths. These are not all security-definer functions; review each warning and set a fixed search path where appropriate.

No production schema, data, user, policy, or API exposure settings were changed as part of this addendum.

## Scope and validation

The integration branch only updates Android build key resolution, Android/iOS CI key injection, and this documentation. It does not modify `MainActivity.kt`, camera code, InventoryBots, or Robbie's bot-training work. CI and live test-account sign-in / tenant isolation checks remain required before this can be considered connected end-to-end.


## Owner confirmation — API schema exposure

On 2026-12-18, the project owner confirmed that `inventory` was added to Supabase Dashboard → Project Settings → API → Exposed schemas. The connected database inspection also confirms that the `authenticated` role has schema USAGE, the `anon` role does not, and all 12 inventory tables have RLS enabled. The dashboard selection itself is owner-reported; the connector cannot independently read that Dashboard setting. This is sufficient to proceed to authenticated API smoke tests, but not to claim that live mobile sign-in, tenant isolation, or inventory synchronization has passed.
