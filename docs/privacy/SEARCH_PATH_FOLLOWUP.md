# Function search_path follow-up

| | |
|---|---|
| **Title** | Pin `search_path` on the five inventory helpers the advisor flagged |
| **Purpose** | Propose a migration that sets a fixed `search_path` on those helpers, without changing what they do. |
| **Status** | Proposed. Not approved. Not deployed. |
| **Date reviewed** | 2026-12-13 |
| **Reviewed against** | `main` at `0a4ffc033a1f9c95886c071dc3d045bcf8c74fe4` (0a4ffc0) |
| **Maintainer** | Unassigned. A named human administrator must approve before any apply. |
| **Applies to** | Nothing, until that approval is recorded. |

This document is a proposal. It does not change `0001_tenant_core.sql` or `0002_count_drafts.sql`, and it does not authorize applying SQL to a hosted database.

Labels used below: **VERIFIED** means read in this repository at that commit, or observed on a throwaway local Postgres 16 cluster. **RECORDED** means written by a person in an issue and not re-checked against the hosted project. **OPEN** means a human decision is still required.

## 1. What the issues say

**RECORDED**, issue #70, comment of 2026-12-12 (Robbie + Claude): the hosted Supabase security advisor reported 0 errors and 5 warnings, `function_search_path_mutable`, for `chain_audit`, `current_user_id`, `reject_change`, `is_member`, and `init_count_session`. The comment calls them non-SECURITY DEFINER helpers and proposes a small migration that pins `search_path`. The same comment lists "The search_path follow-up migration" as still open. Issue #70 is closed. This proposal does not reopen it.

Source: https://github.com/TheCollectiveMind364/Vision-Eyesight/issues/70#issuecomment-7660207634

**VERIFIED:** issue #68 (INV-14, barcode and label OCR) has no written note about `search_path` or this follow-up. Its comments are about on-device scanning. Nothing in #68 changes the function list below.

This repository does not contain a copy of the hosted advisor output. The five names were checked against the migration files instead. No query was run against the hosted project.

## 2. Affected functions

These five are created with no `search_path` setting. **VERIFIED** in the files at the lines below. Each is invoker-rights (`SECURITY DEFINER` is absent).

| Function | Defined | Unqualified names in the body | Fix in this proposal |
|---|---|---|---|
| `inventory.reject_change()` | `0001_tenant_core.sql` lines 196–200 | None. The body raises and reads the trigger variable `tg_table_name`. | `ALTER FUNCTION ... SET search_path = inventory, pg_temp` |
| `inventory.chain_audit()` | `0001_tenant_core.sql` lines 228–244 | Built-ins: `pg_advisory_xact_lock`, `hashtextextended`, `encode`, `sha256`, `convert_to`, `coalesce`, `repeat`, `to_char`. The table reference is `inventory.audit_log`. | Same `ALTER FUNCTION`. Bodies are not rewritten. |
| `inventory.current_user_id()` | `0001_tenant_core.sql` lines 249–250 | None. The body is `select auth.uid()`. | Same `ALTER FUNCTION`. |
| `inventory.is_member(uuid)` | `0001_tenant_core.sql` lines 262–265 | None. The body calls `inventory.has_role` and casts to `inventory.member_role[]`. | Same `ALTER FUNCTION`. |
| `inventory.init_count_session()` | `0002_count_drafts.sql` lines 89–96 | None. The body assigns `new.status`, `new.submitted_by`, and `new.submitted_at`. | Same `ALTER FUNCTION`. |

File: `inventory_service/migrations/proposed/0004_function_search_path.sql`.

The number is 0004 because open draft PR #99 already adds `inventory_service/migrations/proposed/0003_count_assist_tenant_scope.sql`. That file is not on `main`. This proposal does not depend on it. **VERIFIED** 2026-12-13: `main` has no `migrations/proposed/` directory; PR #99's head file list is the 0003 proposal.

`run_tests.sh` applies `migrations/*.sql` only, non-recursive (**VERIFIED**, `inventory_service/tests/run_tests.sh` lines 13–15). CI calls that script (**VERIFIED**, `.github/workflows/inventory-service.yml`). A file under `proposed/` is not applied by that loop.

## 3. Functions checked and left unchanged

These already pin `search_path` to `inventory, pg_temp` at creation. **VERIFIED** by reading each `language` line. They are not altered. `confirm_change`, `decide_approval`, and `submit_count` are in this list.

| Function | Security | `search_path` already set |
|---|---|---|
| `inventory.init_stock()` | DEFINER | `0001_tenant_core.sql` line 209 |
| `inventory.init_policy()` | DEFINER | line 218 |
| `inventory.has_role(uuid, inventory.member_role[])` | DEFINER | line 255 |
| `inventory.needs_approval(uuid, integer, integer)` | DEFINER | line 269 |
| `inventory.write_audit(uuid, text, uuid, jsonb)` | DEFINER | line 280 |
| `inventory.require_member(uuid, inventory.member_role[])` | DEFINER | line 289 |
| `inventory._apply_movement(...)` | DEFINER | line 309 |
| `inventory.confirm_change(...)` | DEFINER | line 359 |
| `inventory.decide_approval(uuid, boolean, text)` | DEFINER | line 452 |
| `inventory.reverse_movement(uuid, text, text)` | DEFINER | line 504 |
| `inventory.init_count_line()` | DEFINER | `0002_count_drafts.sql` line 62 |
| `inventory.submit_count(uuid, jsonb, text)` | DEFINER | line 106 |
| `inventory.cancel_count(uuid, text)` | DEFINER | line 195 |

Their table references use the `inventory.` schema. Unqualified calls in those bodies are built-ins (`jsonb_build_object`, `trim`, `now`, and the same class of `pg_catalog` functions). With `search_path` pinned, `pg_catalog` stays the implicit first schema, so a caller cannot put another schema ahead of it. Rewriting those bodies to spell out `pg_catalog.` would copy the stock, approval, and count logic into a second file. This proposal does not do that.

`inventory.count_assist_tenant()` is not on `main`. Proposed 0003 creates it with `search_path = pg_catalog, pg_temp` already set. This proposal does not change that function.

Test helpers in schema `t`, and `auth.uid()` in `inventory_service/tests/supabase_shim.sql`, are test-only. The shim must not be applied to a hosted project. They are outside this follow-up.

## 4. Risk

An unpinned `search_path` means name lookup follows the session's path. A session can put a schema it can write to ahead of `pg_catalog`. A function that calls an unqualified function then runs the session's object instead of the built-in.

That is privilege escalation when the function is `SECURITY DEFINER`, because the body runs as the owner. The thirteen functions in section 3 are the ones with that property, and they already pin the path. Supabase's database linter (`function_search_path_mutable`) also warns on functions that are not `SECURITY DEFINER`. That is the warning recorded on issue #70.

Of the five, `chain_audit` is the one that calls unqualified functions. It is a `BEFORE INSERT` trigger on `inventory.audit_log`. It is not `SECURITY DEFINER`, so it runs as the user who caused the insert. The only insert path in these migrations is `inventory.write_audit`, which is `SECURITY DEFINER` and already pins `search_path` (**VERIFIED**, section 3). A trigger with no setting of its own inherits the `search_path` in force at the insert. On today's path that inherited value is already `inventory, pg_temp`. Pinning `chain_audit` itself means a later insert path cannot forget. `authenticated` is granted `SELECT` on `audit_log`, not `INSERT` (**VERIFIED**, `0001_tenant_core.sql` lines 617–620).

`reject_change`, `current_user_id`, `is_member`, and `init_count_session` do not look up unqualified objects. Pinning them clears the same advisor warning. It does not change which objects they call. `is_member` is what the member-read policies call (`0001_tenant_core.sql` lines 574–582 and `0002_count_drafts.sql` lines 219–220). Its one call, `inventory.has_role`, keeps its own definer pin.

`SET search_path = inventory, pg_temp` matches the thirteen functions already pinned. `pg_catalog` is still searched first. `pg_temp` is listed, so it is not placed ahead of `inventory`. The alternative, `search_path = ''`, would also satisfy the linter for these five, because their schema objects are already qualified and the built-ins live in `pg_catalog`. This proposal uses the list the rest of the schema already uses, so one convention covers all eighteen functions.

## 5. What the proposed SQL does

1. Stops unless the five invoker-rights helpers are present with the argument counts from 0001 and 0002.
2. Runs `ALTER FUNCTION ... SET search_path = inventory, pg_temp` on each of the five.
3. Does not `CREATE OR REPLACE` any function, and does not change grants, owners, or row-level policies.

Applying it twice sets the same value again.

## 6. How to verify

Script: `inventory_service/tests/proposed/function_search_path_pinned.sql`.

It is not named `tests/test_*.sql`, so `run_tests.sh` does not run it. It expects the shim, 0001, 0002, the test helpers, and proposed 0004, in that order, on an **empty local** database.

The script requires:

- all 18 functions from 0001 and 0002 exist and store `search_path=inventory, pg_temp`;
- every function in schema `inventory` has some `search_path` setting;
- the five helpers are still not `SECURITY DEFINER`;
- `confirm_change`, `decide_approval`, and `submit_count` are still `SECURITY DEFINER`;
- `current_user_id()` still returns the session subject. `test_01` and `test_02` never call it.

**VERIFIED 2026-12-13** on a throwaway Postgres 16.16 cluster started with `initdb` (local socket only, not a hosted database):

- Before 0004, the script stops with `inventory functions with no search_path pin` and names `chain_audit`, `current_user_id`, `init_count_session`, `is_member(p_tenant uuid)`, and `reject_change`. The other 13 already store `search_path=inventory, pg_temp`.
- After 0004, the proposed script passes (6 checks).
- `inventory_service/tests/run_tests.sh` (0001 and 0002 only) passes `test_01` and `test_02`.
- The same `test_01` and `test_02` also pass when 0004 is applied first, on a second throwaway cluster. That is the check that the pin does not change stock, approval, count, audit-chain, or append-only behavior.

Commands and results are in the pull request that adds this file. Do not point any of these scripts at the hosted Supabase project.

## 7. Rollback

If a human has applied the proposed SQL and wants the previous setting back, run only this, as a new reviewed change. It clears the five settings. It does not edit 0001 or 0002, and it does not clear the pins those files already set on the `SECURITY DEFINER` functions.

```sql
begin;
alter function inventory.reject_change()      reset search_path;
alter function inventory.chain_audit()        reset search_path;
alter function inventory.current_user_id()    reset search_path;
alter function inventory.is_member(uuid)      reset search_path;
alter function inventory.init_count_session() reset search_path;
commit;
```

After that reset, the five warnings the advisor reported would return. The `proposed/` files can stay in git. They are the record of the proposal.

Git rollback of this change, before anyone applies the SQL, is reverting the commit that added these files.

## 8. Preservation

| Path | Change |
|---|---|
| `inventory_service/migrations/0001_tenant_core.sql` | Unchanged. |
| `inventory_service/migrations/0002_count_drafts.sql` | Unchanged. |
| `inventory_service/tests/test_01_tenant_core.sql`, `test_02_count_drafts.sql`, `helpers.sql`, `run_tests.sh`, `supabase_shim.sql` | Unchanged. |
| `inventory_service/README.md`, `docs/PROJECT_INDEX.md`, decision records | Unchanged. |
| `docs/privacy/SEARCH_PATH_FOLLOWUP.md` | Added. |
| `inventory_service/migrations/proposed/0004_function_search_path.sql` | Added. Not applied by the test runner. |
| `inventory_service/tests/proposed/function_search_path_pinned.sql` | Added. Not applied by the test runner. |

No existing file was deleted, moved, or edited.

## 9. Open questions

- **OPEN.** Who approves apply, by name and date? This file does not. Repository ownership statements conflict (`docs/OPEN_QUESTIONS_AND_DECISIONS.md` section 1; `docs/governance_and_operations.md` Rule 1). This proposal does not choose the approver.
- **OPEN.** Are the five functions on the hosted project still the versions from 0001 and 0002? The 2026-12-12 comment says the live object count was 18 functions and the advisor named these five. This proposal was not run against that project. A human should confirm the advisor list again before apply, and should not apply this file if the hosted functions differ.
- **OPEN.** Whether to fully qualify `chain_audit`'s built-in calls in a later reviewed change. This proposal leaves the body in 0001 as the only copy of the hash formula.

## Related documents

- `inventory_service/migrations/0001_tenant_core.sql`
- `inventory_service/migrations/0002_count_drafts.sql`
- `inventory_service/migrations/proposed/0004_function_search_path.sql`
- `inventory_service/tests/proposed/function_search_path_pinned.sql`
- `inventory_service/README.md`
- Issue #70, https://github.com/TheCollectiveMind364/Vision-Eyesight/issues/70#issuecomment-7660207634
- Issue #68, https://github.com/TheCollectiveMind364/Vision-Eyesight/issues/68 (no `search_path` note)
- Draft PR #99 (proposed `0003`; not a dependency)
- Supabase database linter, `function_search_path_mutable`: https://supabase.com/docs/guides/database/database-linter?lint=0011_function_search_path_mutable
- PostgreSQL `search_path`: https://www.postgresql.org/docs/current/runtime-config-client.html#GUC-SEARCH-PATH
