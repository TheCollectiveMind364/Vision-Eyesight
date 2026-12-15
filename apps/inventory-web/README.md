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

## Developer quick start

From the repository root on the inventory cloud preview branch (PR 153), create
your own feature branch. Node 22+, npm and Python 3 are enough for web practice.

    git switch -c feature/my-inventory-change
    cd apps/inventory-web
    npm ci --ignore-scripts --prefix ../InventoryBots/Lab
    bash check.sh
    node build.mjs
    python3 -m http.server 43127 --bind 127.0.0.1 -d public

Visit http://127.0.0.1:43127/ and use practice without signing in. No hosted
account is needed for local testing. Push your feature branch and request review
against ai/codex/inventory-cloud-preview while PR 153 is open.

- Web UI and math live in public/. Modify Swift lesson sources in ../InventoryBots
  and regenerate exports on a Swift host. Run ../InventoryBots/verify.sh from
  its directory for native checks. Keep private evaluations out of web exports.
- The private learning_releases table stores immutable-by-convention snapshots
  of synthetic teaching material. After preview.sql apply db/learning.sql once
  to isolated staging. Review the exports before generating SQL with
  node db/release.mjs. A staging maintainer can run that SQL to append a release.
  Identical content is deduplicated by SHA-256. The website serves its bundled
  exports, so a database insert alone does not update the website.
- The Vercel project collective-inventory-staging has a blank Production page.
  Preview is a manual upload of build.mjs, vercel.json and tracked public files
  only. Git pushes do not deploy. Keep Production blank and preview protected.
  Do not share login sessions or automation secrets.
- GitHub repository permissions, Supabase organization access, shop membership
  and Vercel preview access are independent. Use a personal account for each.
  Never use a real shop as a test tenant.
