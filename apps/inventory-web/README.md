# Inventory staging preview

Run `node build.mjs` and `python3 -m http.server 43127 -d public` for offline practice.
The build generates public/config.json. For Vercel Preview only, configure
SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY for a separate empty staging project.
Only use a publishable key. Anyone loading the preview can read it.

Apply inventory_service/migrations/0001_tenant_core.sql and 0002_count_drafts.sql
from the repository, then db/preview.sql, in order in staging only.
Reading counts requires an authenticated account with active shop membership.
The preview cannot approve or post counts. Use synthetic data only.
Camera capture, Swift validation and local model inference remain outside this web app.

## Checks

From this folder run

    node --check public/app.mjs
    node tests/math.mjs
    npm ci --prefix ../InventoryBots/Lab
    NODE_PATH="$PWD/../InventoryBots/Lab/node_modules" node tests/isolation.cjs

The isolation test uses disposable in-memory PostgreSQL. It does not authenticate
against hosted Supabase. Regenerate practice data with bash export.sh on a Swift host.
