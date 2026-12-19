# inventory_service — tenant core (INV-10)

**Status:** Architecture approved (D-INV-01A, December 11, 2026). Supabase project provisioning and initial setup are confirmed complete by the project owner. The migrations remain unverified against the live project; mobile authentication, tenant onboarding, and live integration are not yet complete.
**Contributor:** claude
**Date:** December 7, 2026
**Plan:** `docs/research/inventory/INVENTORY_BUILD_PLAN.md` (PR #58), task INV-10, rules N1–N4.

## Worker scope update · December 16, 2026

[Migration 0003](migrations/0003_worker_scope.sql) requires one restricted worker login per company. A trusted administrator binds its database role OID and name to one tenant. There are no default assignments. The login may inherit count_assist or use SET ROLE. A shared, unassigned login receives no company data and cannot create drafts. Supply a separate credential and connection pool per company before enabling this path. Never send worker credentials to a device or a model.

[Worker tests](tests/test_03_worker_scope.sql) · [evidence, limitations and deployment prerequisites](../apps/InventoryBots/Academy/records/2026-12-16/shelf-relations/WORKER.md). This is an offline candidate. The earlier inventory description and 106-check baseline below remain for reference.

## What it is

The database for Collective Vision inventory: each business's data kept apart, stock changes that can't be edited after the fact, and a rule that only a signed-in person can turn a number into a record. The rules live in Postgres, so a bug in an app or a leaked service key can't get around them.

| File | What it does |
|---|---|
| `migrations/0001_tenant_core.sql` | Tables, row-level security, grants, and the three write functions |
| `migrations/0002_count_drafts.sql` | Daily count drafts: the AI fills out the count sheet, a person reviews and submits it |
| `tests/test_01_tenant_core.sql`, `tests/test_02_count_drafts.sql` | 106 checks, synthetic data only |
| `tests/helpers.sql` | Shared test helpers |
| `tests/supabase_shim.sql` | Stand-in for Supabase's roles and `auth.uid()`. **Tests only.** Never apply it to a Supabase project. |
| `tests/run_tests.sh` | Spins up a throwaway Postgres (or uses `DATABASE_URL`) and runs everything |
| `../.github/workflows/inventory-service.yml` | Runs the tests on every PR that touches this folder |

## How a change gets written

Nobody inserts into the stock tables. There are three functions, and only signed-in people (`authenticated`) can call them:

- **`inventory.confirm_change(tenant, product, operation, quantity, expected_on_hand, reason, idempotency_key, source, suggestion)`**
  - Under the threshold, the movement is recorded now.
  - Over the threshold, it becomes a pending request for a manager.
  - A manager's own change is recorded directly unless the business turns on `two_person_rule`.
- **`inventory.decide_approval(request, approve, reason)`** — managers and owners only. It's rejected if stock moved after the request.
- **`inventory.reverse_movement(movement, reason, idempotency_key)`** — managers and owners only. It writes a new row with the opposite delta.

Everything matches the apps (`apps/collective-vision-*/…/Inventory*`):

- the operations: set on hand, receive, deduct
- "stock changed since this review was prepared"
- the threshold: 10 units or 20%, using `max(before, 1)`
- reversals as new rows
- a required reason on every change

## Daily count drafts (0002)

This is the flow Robbie described: the AI takes the count and opens it like a pull request, and a person reviews it and sends it.

1. **The AI drafts.** `count_assist` creates a `count_sessions` row and one `count_lines` row per item it saw, each pointing at its suggestion. The database fills in the AI's number and the on-hand at draft time, so the AI can't fake either. A draft changes no stock.
2. **A person reviews.** Staff open the draft and see every line: what the AI counted, what the system expected, and any item the AI couldn't see (no number).
3. **They submit, with any edits.** Call `inventory.submit_count(session, {"<line id>": 36, ...})`. Unedited lines take the AI number, and edited lines take the person's. Every line posts through `confirm_change`, so the 0001 rules apply line by line:
   - A small difference posts right away.
   - A big difference waits for a manager in the normal approval queue.
   - **Stale lines** (stock moved after the draft, say a delivery got recorded mid-count) don't post. Everything else does, and the count shows `partially_posted`.
   - Submitting again after seeing the stale flag posts those lines against current stock.
4. **Managers can cancel a bad draft** with a reason. That never undoes anything already posted.

Each line records whether the person edited the AI's number. That's the accuracy data INV-20 needs.

## What the tests prove

- **The AI can't write records.** `count_assist` can insert suggestions and that's it. It can't call the write functions even with a forged manager session, and it can't touch stock or read records.
- **`service_role` can't either.** It bypasses row-level security in Supabase, but it has no grants here.
- **Businesses are isolated.** Business B can't read or change any of A's products, stock, movements, requests, people or audit rows.
- **History is append-only.** Nobody can update or delete movements or audit rows, the table owner included (a trigger blocks it).
- **Approvals hold up.** Staff can't approve. A stale approval is refused. Two-person rule works when it's on.
- **AI-assisted counts keep the AI's number next to the human's,** so you can see the edit. The suggestion has to belong to the same product.
- **Offline retries don't double-count.** The same idempotency key replays the first result.
- **The audit trail is tamper-evident.** It's hash-chained per business, a recompute verifies it, and an edited row breaks it.

## Run it

```bash
inventory_service/tests/run_tests.sh                     # local Postgres 15+ binaries
DATABASE_URL=postgresql://... inventory_service/tests/run_tests.sh   # an empty database
```

## Decisions this needs (nothing here settles them)

| Item | What this draft assumes | Decide in |
|---|---|---|
| Hosting | Supabase Postgres. It also runs on plain Postgres. | INV-01 |
| Who confirms vs approves | Any member confirms. Over the threshold needs a manager. A manager's own change counts as approved. | INV-03 |
| Two-person rule default | Off per business, can be switched on | INV-03 |
| Who can reverse | Managers and owners. **The apps let anyone reverse**, so this is a conflict. | INV-03 |
| AI worker tenant scoping | One `count_assist` role, scoped per job in the worker. Move to per-tenant credentials before Facility tier. | INV-15, INV-31 |
| Offline PIN approvals | Not accepted here. Only server-verified sessions write records (`docs/manager-approval-auth-contract.md`). | INV-12, INV-18 |

## Not in this PR

- The signed daily audit anchor sent to the Hive (INV-11)
- App sign-in (INV-12)
- Photo storage (INV-13)
- The AI worker (INV-15)
- Moving stock between locations. The apps don't do it yet.

The `inventory` schema also has to be added to Supabase's exposed schemas before the apps can call it.


## Policy decision update — December 9, 2026 (D-INV-03)

The initial approval policy is now approved; see `docs/decisions/2026-12-09-inventory-approval-policy.md`. The previous INV-03 assumptions in this proposal are superseded only where they conflict with that decision: every AI-assisted count requires named human confirmation; manager approval triggers at 10 units OR 20% variance; reversals are manager/owner-only; and an enabled two-person rule requires a different approver.

This README describes the approved database design and local test foundation, not proof of live deployment. The Supabase project is provisioned; an authorized maintainer must verify the migrations, exposed `inventory` schema, grants, functions, and FORCE RLS policies in the live project before app integration. The approved identity provider is Supabase Auth. Tenant-role administration and membership onboarding still need implementation. In particular, do not treat the mobile apps' device-local PIN label as an authenticated company role.


## Platform architecture decision — December 11, 2026 (D-INV-01A)

Supabase Auth + Supabase Postgres are approved for online inventory identity and the authoritative inventory database. Render remains the Hive gateway; it is not the inventory system of record. See `docs/decisions/2026-12-11-inventory-platform-architecture.md`.

The Supabase project is provisioned and its dashboard reference is recorded in `docs/supabase_project.md`. Before app integration is considered complete, verify the migrations and exposed `inventory` schema on the live project, configure tenant memberships/roles, and supply only the public project URL and anon/publishable key through secure app configuration. Do not place service-role keys or database credentials in either mobile app. Issue #70 tracks cross-platform Supabase Auth and tenant sign-in. Device-local JSON remains an offline cache/draft only until the server integration is complete.
