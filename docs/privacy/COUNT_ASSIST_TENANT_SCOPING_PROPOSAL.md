# Count Assist tenant scoping — proposal

| | |
|---|---|
| **Title** | Tenant-scope the shared `count_assist` database role |
| **Purpose** | Propose a database check so the AI worker can read and draft for one business per job. |
| **Status** | Proposed. Not approved. Not deployed. |
| **Date reviewed** | 2026-12-13 |
| **Reviewed against** | `main` at `0a4ffc033a1f9c95886c071dc3d045bcf8c74fe4` (0a4ffc0) |
| **Maintainer** | Unassigned. A named human administrator must approve before any apply. |
| **Applies to** | Nothing, until that approval is recorded. |

This document is a proposal. It does not change `0001_tenant_core.sql` or `0002_count_drafts.sql`, and it does not authorize applying SQL to a hosted database.

Labels used below: **VERIFIED** means read in this repository at that commit, or observed on a throwaway local Postgres 16 cluster. **ASSUMPTION** means a planning input this repository does not prove. **RECOMMENDATION** is the option this proposal asks humans to accept. **OPEN** means a human decision is still required.

## 1. Verified finding

`count_assist` is one shared `nologin` role (VERIFIED, `inventory_service/migrations/0001_tenant_core.sql` lines 28–31). It is the AI worker's database role. Human members are isolated by `inventory.is_member(tenant_id)`. The worker is not a member, and its policies do not check a tenant.

Policies in force on `main` at 0a4ffc0:

| File | Lines | Policy | Effect |
|---|---|---|---|
| `inventory_service/migrations/0001_tenant_core.sql` | 601 | `assist_insert` on `inventory.suggestions`, `to count_assist`, `with check (true)` | Insert a suggestion in any tenant. |
| `inventory_service/migrations/0001_tenant_core.sql` | 602 | `assist_read` on `inventory.products`, `to count_assist`, `using (true)` | Read every tenant's products. |
| `inventory_service/migrations/0002_count_drafts.sql` | 221–222 | `assist_insert` on `inventory.count_sessions` and `inventory.count_lines`, `with check (true)` | Open a draft and add lines in any tenant. |
| `inventory_service/migrations/0002_count_drafts.sql` | 237 | `assist_read` on `inventory.suggestions`, `using (true)` | Read every tenant's suggestions. |

The same files say the worker is scoped per job in the worker, and they mark a move to per-tenant credentials before Facility tier as an opinion (VERIFIED, `0001_tenant_core.sql` lines 598–600; `inventory_service/README.md` decision table, "AI worker tenant scoping", pointing at INV-15 and INV-31). The database does not enforce that opinion.

Column grants limit which columns the role can see. They do not limit which tenant. VERIFIED grants:

- Products, select: `id`, `tenant_id`, `location_id`, `name`, `sku`, `barcode`, `description` (`0001_tenant_core.sql` lines 629–630).
- Suggestions, insert: `tenant_id`, `product_id`, `suggested_quantity`, `confidence`, `model_ref`, `prompt_version`, `evidence`, `hidden_stock_possible` (lines 626–628). Select: `id`, `tenant_id`, `product_id`, `suggested_quantity` (`0002_count_drafts.sql` line 238).
- Count sessions, insert only: `id`, `tenant_id`, `location_id`, `count_date`, `note` (line 234).
- Count lines, insert only: `tenant_id`, `session_id`, `product_id`, `suggestion_id` (line 235).

`count_assist` has no select grant on stock, movements, count sessions, or count lines. Existing tests already require those reads to fail with SQLSTATE `42501` (VERIFIED, `inventory_service/tests/test_01_tenant_core.sql`). This proposal does not add those grants.

FORCE ROW LEVEL SECURITY is on for these tables (VERIFIED, `0001_tenant_core.sql` lines 562–571 and `0002_count_drafts.sql` lines 216–217). A permissive policy of `true` is what lets the role through.

## 2. Risk

One worker role can read every business's catalog (names, SKUs, barcodes, descriptions, locations) and every business's AI suggestion quantities. It can also file a suggestion or a count draft in any business whose ids it knows or guesses.

A draft still does not change stock. A person has to submit it, and `count_assist` cannot call `confirm_change` (VERIFIED, N1 in `0001_tenant_core.sql` lines 10–13, and the grants at lines 632–636). The gap is privacy and draft integrity, not a silent stock write.

The worker is not built yet (VERIFIED, `inventory_service/README.md` "Not in this PR": the AI worker, INV-15). The hole is in the schema the worker is expected to use. Isolation today depends on that future worker only querying the tenant it was given.

D-INV-01A says row-level security and grants are the tenant boundary, and a client-supplied tenant id is not trusted without a server-side check (VERIFIED, `docs/decisions/2026-12-11-inventory-platform-architecture.md`, security requirements). The `count_assist` policies are the place that decision is not yet applied.

## 3. What the composite foreign keys already guarantee

These keys keep every reference inside one row on a single `tenant_id` (VERIFIED):

- `products` and `locations` are unique on `(tenant_id, id)` (`0001_tenant_core.sql` lines 75 and 89).
- A suggestion's `(tenant_id, product_id)` must match a product (`0001_tenant_core.sql` line 119).
- A count session's `(tenant_id, location_id)` must match a location when `location_id` is set (`0002_count_drafts.sql` lines 37–38). `location_id` itself is nullable (line 29), and `tenant_id` references `tenants(id)` (line 28), so a session with no location can name any existing tenant.
- A count line's session, product, and suggestion must share that line's `tenant_id` (`0002_count_drafts.sql` lines 55–57).

A row cannot point at tenant A's product and tenant B's session at the same time. The worker can still choose which tenant the whole row belongs to, because the insert policies are `with check (true)`.

Reads have no foreign key to hide behind. `using (true)` returns every tenant's granted columns.

## 4. Options

Three ways to bind a job to one tenant. All three leave human membership policies as they are.

### Option A — Per-job tenant claim in the JWT, checked by policies

The job issuer signs a short-lived JWT:

```json
{ "role": "count_assist", "tenant_id": "<one tenant uuid>", "exp": "<soon>" }
```

PostgREST checks the signature, runs `SET LOCAL ROLE` to the `role` claim, and stores the claims for that request. The database policies allow a row only when `tenant_id` equals the `tenant_id` claim.

VERIFIED outside this repository, from PostgREST's authentication reference (read 2026-12-13, <https://docs.postgrest.org/en/v16/references/auth.html>): a valid JWT `role` claim causes `SET LOCAL ROLE` for that HTTP request, and the database administrator must already have run `GRANT <role> TO authenticator`. The authenticator role is documented as `NOINHERIT`. Claims are the signed JWT payload.

VERIFIED in this repository: `auth.uid()` reads `request.jwt.claims` (and `request.jwt.claim.sub`) in the test shim (`inventory_service/tests/supabase_shim.sql` lines 14–21). The proposed helper reads `tenant_id` from that same claims object. It does not create or replace `auth.jwt()`.

ASSUMPTION, to confirm against current Supabase docs before any apply: hosted Supabase Auth user tokens keep `role` as `authenticated`. The documented custom-claims hook adds claims such as `user_role` on that user token (<https://supabase.com/docs/guides/api/custom-claims-and-role-based-access-control-rbac>, read 2026-12-13). That is a different path. This proposal uses a separate worker JWT whose `role` is `count_assist`, so the worker stays off the human write functions. This repository does not prove the hosted project will accept that role claim. A human has to confirm it before apply.

A direct SQL session can `set_config('request.jwt.claims', ...)` itself. The tests do this on purpose. The claim is authoritative when the worker talks to the HTTP API and cannot run `set_config`. PostgREST's discussion of the gateway path describes `set_config` as living in `pg_catalog`, which that API does not expose (source: PostgREST discussion #5442, read 2026-12-13). This repository does not prove the hosted gateway's exposure list.

### Option B — Tenant-scoped security-definer function

Take away the worker's table grants. Give it `EXECUTE` on functions that insert and read. The function looks up a job row by a token hash the issuer stored, and uses the `tenant_id` on that row. The worker passes the token, not a tenant id.

This holds even if the worker has a SQL session and can set GUCs, because the tenant comes from a row the worker cannot update. It is also a larger contract: new job table, token hashing, expiry, and functions that run as the owner.

SECURITY DEFINER functions in this schema run as the owner with `search_path` pinned (VERIFIED, for example `inventory.init_count_line` in `0002_count_drafts.sql` lines 61–62). The table owner bypasses row-level security unless FORCE applies and the owner is not a superuser and does not have `BYPASSRLS`. On the local test cluster the owner is a superuser, so those functions bypass FORCE RLS. A missed predicate in a new definer function would read every tenant. The approved boundary in D-INV-01A is RLS plus grants. Option B moves the boundary into function bodies.

### Option C — Session setting

The worker runs `set_config('inventory.tenant_id', '<uuid>', true)` and policies compare `tenant_id` to that setting. Transaction-local (`true`) avoids leaving the value on a pooled connection after commit.

`count_assist` can call `set_config`. The role the policy constrains is the role that chooses the tenant. A bug, a reused session, or any SQL the worker can run can point the setting at a different business. This stops a query that forgets a `WHERE tenant_id` only when the worker set the right value and does not change it. That is the same trust model the schema already documents: scoping lives in the worker.

## 5. Recommendation

**RECOMMENDATION: Option A.** Per-job `tenant_id` claim in a worker JWT, checked by restrictive row-level policies.

Reasons:

1. D-INV-01A already makes RLS the tenant boundary. Option A puts the worker under that boundary. Option B steps around FORCE RLS. Option C leaves the worker free to name any tenant.
2. Human checks use `auth.uid()` from the JWT (`0001_tenant_core.sql` lines 249–265). A `tenant_id` claim is the same kind of server-set fact. The AI stays out of `memberships`, so `require_member` still means a signed-in person (lines 285–299).
3. On the PostgREST path the worker cannot rewrite the claim. The issuer, which holds the JWT secret, puts one `tenant_id` in a short-lived token. The worker does not get that secret and does not get a database password. `count_assist` stays `nologin`.
4. The worker does not exist yet, so there is no deployed client to migrate. The schema can start requiring the claim before the first job runs.

Use Option B instead, and do it before issuing any database login, if humans decide the worker will connect with SQL rather than the HTTP API. On a direct connection, Option A and Option C are equally forgeable. This proposal does not build Option B.

Option C is not recommended.

Per-tenant database roles and a separate database per Facility tenant stay INV-31. This proposal is the in-project check for the shared role. It does not replace a silo deployment.

## 6. What the proposed SQL does

File: `inventory_service/migrations/proposed/0003_count_assist_tenant_scope.sql`.

It is a proposal. The header says so. `inventory_service/tests/run_tests.sh` applies `migrations/*.sql` only, non-recursive (VERIFIED, lines 13–15). CI uses that script (VERIFIED, `.github/workflows/inventory-service.yml`). A file under `migrations/proposed/` is not applied by that loop. Moving it up to `migrations/` would make the existing tests fail closed, because `test_01` and `test_02` insert as `count_assist` with no tenant claim.

The file:

1. Refuses to continue unless the five permissive `count_assist` policies from 0001 and 0002 are still present, with expression text `true`.
2. Adds `inventory.count_assist_tenant()`, which reads `tenant_id` from `request.jwt.claims` (falling back to `request.jwt.claim`). Missing, empty, malformed, or non-uuid input returns null.
3. Grants `EXECUTE` on that function to `count_assist` only.
4. Adds **restrictive** policies on the five commands that today use `true`:
   - select `products`
   - select and insert `suggestions`
   - insert `count_sessions`
   - insert `count_lines`
   - expression: `tenant_id = inventory.count_assist_tenant()`
5. If the `authenticator` role exists, grants `count_assist` to it so PostgREST can `SET ROLE`. The test shim does not create `authenticator`; the grant is skipped there.

Permissive policies for one command are combined with OR. A second permissive policy would not constrain `using (true)`. Restrictive policies are combined with AND, so `true AND tenant_id = claim` is the tenant check. Restrictive policies do not grant access by themselves. This file leaves the 0001 and 0002 policies in place. Dropping those policies without adding a permissive replacement would deny `count_assist` entirely.

Null claim means the comparison is not true. Selects return no rows. Inserts fail with SQLSTATE `42501`.

The policies are `TO count_assist`. They do not apply to `authenticated`.

No new table grants. `count_assist` still cannot select drafts, stock, or movements. A count session id is one of the columns it may insert, so a job can choose the draft id without reading the row back. Line ids stay server-generated and unreadable by this role (OPEN, if a future worker protocol needs them).

## 7. Rollout

Do not apply this to the hosted Supabase project as part of accepting the text. The inventory README and D-INV-01A both say the live migrations are not yet verified.

1. A named human administrator records approval (name and date) in a decision record. Repository ownership statements conflict (`docs/OPEN_QUESTIONS_AND_DECISIONS.md` section 1; `docs/governance_and_operations.md` Rule 1). This proposal does not choose the approver.
2. Confirm, against current Supabase documentation, that a worker JWT with `"role": "count_assist"` is accepted by the hosted API, and that `authenticator` is `NOINHERIT`.
3. Confirm the worker will use that HTTP API and will not receive a database password, the service-role key, or the JWT secret.
4. On a throwaway database, run the negative test in section 9. Do not point it at a hosted database.
5. Build the issuer in a later change: one tenant per token, short `exp`, `role` = `count_assist`, `tenant_id` set by the issuer. The worker sends that token as its job credential and discards it when the job ends. No issuer is in this proposal.
6. In that same later, approved change: update `test_01` and `test_02` so `count_assist` sets a tenant claim, copy the reviewed SQL to a new file `inventory_service/migrations/0003_count_assist_tenant_scope.sql`, and keep this `proposed/` file. Do not edit 0001 or 0002.
7. Apply the promoted migration to the hosted project only after a human has verified that 0001 and 0002 on that project match the repository. Re-run the negative test against a copy or a maintenance window the human chooses. This proposal does not include that step.
8. Confirm `GRANT count_assist TO authenticator` succeeded, and that `authenticator` did not gain table privileges from the grant (it should be `NOINHERIT` and then `SET ROLE`).

Until step 6, the existing CI suite keeps passing, because it never loads the proposed file. VERIFIED locally: `inventory_service/tests/run_tests.sh` on throwaway Postgres 16.16 passed `test_01` and `test_02`, including "count_assist can write a suggestion" with no tenant claim.

## 8. Rollback

If a human has applied the proposed SQL and wants the old behavior back, run only this, as a new reviewed change. It drops objects this proposal adds. It does not edit 0001 or 0002. Their permissive policies remain, which restores today's `count_assist` access.

```sql
begin;
drop policy if exists assist_tenant_read on inventory.products;
drop policy if exists assist_tenant_read on inventory.suggestions;
drop policy if exists assist_tenant_insert on inventory.suggestions;
drop policy if exists assist_tenant_insert on inventory.count_sessions;
drop policy if exists assist_tenant_insert on inventory.count_lines;
drop function if exists inventory.count_assist_tenant();
commit;
```

`REVOKE count_assist FROM authenticator` belongs in that rollback only after a human checks this proposal's migration is what granted it. Revoking a grant made for another reason would break role switching.

Dropping the function and the restrictive policies restores the permissive `true` policies. A worker JWT that is still valid can read and draft every tenant again, which is today's behavior and the point of this rollback. Revoke `count_assist` from `authenticator` in the same rollback when the goal is to stop PostgREST from assuming the worker role at all. After that revoke, a token whose `role` is `count_assist` fails at `SET ROLE`, including tokens that have not expired yet.

The `proposed/` files can stay in git after a rollback. They are the record of the proposal.

## 9. How to verify — cross-tenant negative test

Script: `inventory_service/tests/proposed/count_assist_cross_tenant_negative.sql`.

It is not named `tests/test_*.sql`, so `run_tests.sh` does not run it. It expects the shim, 0001, 0002, the test helpers, and the proposed migration, in that order, on an **empty local** database. The shim is a test stand-in. Never apply `tests/supabase_shim.sql` to a hosted Supabase project.

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/supabase_shim.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/0001_tenant_core.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/0002_count_drafts.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/helpers.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/migrations/proposed/0003_count_assist_tenant_scope.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f inventory_service/tests/proposed/count_assist_cross_tenant_negative.sql
```

`DATABASE_URL` must be a throwaway database. The script's negative cases:

- No claim, malformed claims, or a non-uuid `tenant_id`: `count_assist_tenant()` is null, product and suggestion reads return no rows, inserts fail with `42501`.
- A claim for a tenant with no rows: reads return no rows, and an insert into tenant A fails with `42501`.
- A claim for tenant A: the role sees tenant A's product and not tenant B's product or suggestion. It can insert a suggestion, a draft, and a line for A. Inserts that name tenant B fail with `42501`.
- A suggestion that pairs tenant A's id with tenant B's product fails with `23503` (composite foreign key).
- A count line that pairs tenant A's draft with tenant B's product is not stored. The observed SQLSTATE is `23502`: `init_count_line` is `BEFORE INSERT` and assigns null to `expected_on_hand` when that product has no stock row in tenant A, and the column is `NOT NULL`. The foreign-key SQLSTATE for this shape of mix is the suggestion insert, not the line insert.
- Switching the claim to tenant B hides tenant A's product and suggestion, and an insert into tenant A fails with `42501`.
- `count_assist` still cannot select count sessions, count lines, movements, stock, or the `evidence` column (`42501`).
- Staff of tenant A, as `authenticated`, still see only tenant A. The new policies are `TO count_assist`.

The script sets `request.jwt.claims` for the session because psql autocommit would drop a transaction-local setting between statements. That simulates the claim a gateway installs. It does not prove a direct SQL session cannot forge the claim. Signature checks stay in the gateway.

**VERIFIED 2026-12-13:** on a throwaway Postgres 16.16 cluster started with `initdb` (local socket only, not a hosted database), the proposed migration applied and all 41 checks in the negative script passed. The same machine's run of `inventory_service/tests/run_tests.sh` passed `test_01` and `test_02` without the proposed migration loaded.

## 10. Preservation

| Path | Change |
|---|---|
| `inventory_service/migrations/0001_tenant_core.sql` | Unchanged. |
| `inventory_service/migrations/0002_count_drafts.sql` | Unchanged. |
| `inventory_service/tests/test_01_tenant_core.sql`, `test_02_count_drafts.sql`, `helpers.sql`, `run_tests.sh` | Unchanged. |
| `inventory_service/README.md`, `docs/PROJECT_INDEX.md`, decision records | Unchanged. This proposal does not rewrite them. |
| `docs/privacy/COUNT_ASSIST_TENANT_SCOPING_PROPOSAL.md` | Added. |
| `inventory_service/migrations/proposed/0003_count_assist_tenant_scope.sql` | Added. Not applied by the test runner. |
| `inventory_service/tests/proposed/count_assist_cross_tenant_negative.sql` | Added. Not applied by the test runner. |

No existing file was deleted, moved, or edited. Rollback of a future apply is section 8. Rollback of this git change is reverting the commit that added the three files.

## 11. Security and privacy

The change narrows `count_assist` to one tenant per verified job token, for the columns that role can already read and the inserts it can already make. It does not give the role stock, movements, audit rows, or the human write functions. It does not change member policies. It does not put a credential, a JWT secret, or a tenant's real data in the repository. The negative test uses synthetic shop names.

The privacy gain exists on the gateway path described in Option A. A worker that is handed a SQL login can set the claim to any tenant, and this SQL will honor it. Do not treat the policies as proof against that connection.

`service_role` is unchanged: BYPASSRLS in Supabase, and no grants on these tables (VERIFIED, `0001_tenant_core.sql` lines 608–615).

## 12. Open questions

- **OPEN.** Who approves apply, by name and date? This file does not.
- **OPEN.** Which process mints the worker JWT, and where the JWT secret lives? It must not live in the mobile apps (D-INV-01A).
- **OPEN.** Will the worker use the HTTP API or a direct database connection? A direct connection means stop and review Option B before issuing a login.
- **OPEN.** Does the hosted project already have 0001 and 0002 applied? The repository says that is unverified. This proposal was not run against that project.
- **OPEN.** Does hosted Supabase accept a non-user JWT with `role` = `count_assist`? Confirm against current vendor docs before apply.
- **OPEN.** INV-31 silo deployment for Facility tier stays a separate decision. This proposal does not set that schedule.
- **OPEN.** If a later worker needs to read back line ids, that is a new grant plus a restrictive select policy. It is out of scope here.

## Related documents

- `inventory_service/migrations/0001_tenant_core.sql`
- `inventory_service/migrations/0002_count_drafts.sql`
- `inventory_service/README.md`
- `inventory_service/migrations/proposed/0003_count_assist_tenant_scope.sql`
- `inventory_service/tests/proposed/count_assist_cross_tenant_negative.sql`
- `docs/decisions/2026-12-11-inventory-platform-architecture.md` (D-INV-01A)
- `docs/research/inventory/INVENTORY_BUILD_PLAN.md` (INV-15, INV-31)
- `docs/OPEN_QUESTIONS_AND_DECISIONS.md`
- `docs/PRESERVATION_AND_CHANGE_POLICY.md`
