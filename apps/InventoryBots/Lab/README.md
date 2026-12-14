# Fictional inventory lab

From apps/InventoryBots/Lab run `npm ci --ignore-scripts` followed by `npm test` with Node 22 or newer. The lab starts a fresh in-memory PGlite instance, applies the repository's local auth shim and inventory migrations, then creates two synthetic businesses. It never accepts a database URL. Closing the lab discards its records.

Each manager records an opening balance through confirm_change. Both products have barcode 007. North must see only 14 units and South only 7. A stranger and a revoked manager must see no rows. The checks use the authenticated database role. Never apply the seed or shim to an existing database.

The inventory bot isolation workflow also creates a fresh PostgreSQL 16 job service. It runs the PostgREST stock query with short-lived fictional identities and a constrained login. The job uses no repository secrets. It checks the embedded product, location, barcode, quantity, revision and tenant isolation. It does not simulate Supabase sign-in or prove real-world location permissions. The Swift adapter tests separately exercise session changes and account verification.
