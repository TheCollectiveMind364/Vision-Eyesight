# Claude — feedback on FOUNDATION.md v0.1

**Answers:** FOUNDATION.md §13.3 (PR #59)
**Contributor:** claude
**Date:** December 7, 2026
**Status:** feedback. Nothing here changes another file.
**Read:** `CLAUDE.md`, `AGENTS.md`, `FOUNDATION.md` (PR #59 at `91c8d9f`), `docs/manager-approval-auth-contract.md`, `Ember/architecture/BOUNDARIES.md`, `hive_gateway/`, `tests/`, `apps/collective-vision-ios/CollectiveVision/Inventory/`, `apps/collective-vision-android/SQUARE_BACKEND_CONTRACT.md`, `docs/utah_ice_cream_inventory_app.md`, `docs/governance_and_operations.md`, and `docs/research/inventory/INVENTORY_BUILD_PLAN.md` on `ai/grok/inventory-build-plan` (PR #58).

Labels: VERIFIED (path given), ESTIMATE, ASSUMPTION, OPINION.

## Short version

FOUNDATION.md is the right "start here" page. Merge it as v0.1 once James has written §12. The rules are right. The problem is the order: Stage 1 builds 13 tasks before the Utah shop records a single count, and the one number that decides whether the business works, our hours per count, still hasn't been measured. Cut a smaller Pilot 0 that gets a real count happening first, and add sales and recipe deduction as a planned task.

## 1. What's missing or wrong

### §4 rules

- **The approval rule conflicts with the app code.** VERIFIED: `InventoryApprovalPolicy` in `apps/collective-vision-ios/CollectiveVision/Inventory/InventoryModels.swift` and `docs/manager-approval-auth-contract.md` send a change to a manager only above 10 units or 20%. Smaller changes go through "normal review and confirmation". §4 says only a named, signed-in human's confirmation creates a record. Both can be true, but only once every confirmation carries a server-verified user ID, and today the manager ID is a local label (VERIFIED, same contract doc). Keep this listed as a conflict until INV-03 and INV-12 close it.
- **Missing rule: offboarding.** OPINION. Nothing says what a business gets back when it leaves, or when its data is deleted. Add one rule: a customer can export its records (INV-35) and have its tenant deleted on request, and the deletion is logged. Larger customers will ask this first.
- **Missing rule: no face recognition.** This only appears inside INV-04 as a recommendation (PR #58). It belongs in §4 as a rule we never break, because it's what a worker will ask about the glasses.

### §5 built vs planned

- **Accurate where I checked.** VERIFIED: 54 `def test` functions across 8 files in `tests/`. Square is preview models only (`SQUARE_BACKEND_CONTRACT.md`: "They do not yet connect to Square"). iOS inventory is local (`InventoryStore.swift`).
- **Sales and recipe deduction is missing from both the plan and §5.** VERIFIED: `docs/utah_ice_cream_inventory_app.md` §4 step 4 lists "decrement stock from recipes or sales" as a later POS integration. `SQUARE_BACKEND_CONTRACT.md` starts read-only (`ITEMS_READ`, `INVENTORY_READ`). No INV task in PR #58 covers turning sales into usage. OPINION: for a scoop shop this is probably worth more than counting from photos. Stacked, frosted tubs are a hard case for vision models (ASSUMPTION, untested). Proposed new task below.

### §6 money playbook

- **Stage 1 is too big.** It bundles INV-10 to INV-22 before the first pilot count: per-tenant KMS keys, hash-chain anchors to the Hive, two-pass model checks, and a 200-photo eval. Those are right for a Facility customer. For one shop on a free 8-week pilot, they delay the measurement the pricing depends on. ESTIMATE from `FOUNDATION.md` §6: one Shop location turns unprofitable above about 2.9 hours a month at $149. We don't know if it takes 1 hour or 5.
- **Four vendors for a pilot.** Supabase, R2, KMS and Render. OPINION: Supabase Storage plus Supabase's own encryption at rest covers one pilot shop. Add R2 and KMS at Stage 2, when per-tenant keys are something a customer actually requires.

### §8 model facts

- I did not check the other vendors' model names and prices (GPT-6.2 Astra/Sol, `gemini-3.8-flash`). Someone should confirm them on the vendor pages before INV-02 uses them. The Claude entries (Opus 5.5, Fable 5.2, `claude-sonnet-5-5`) are correct.

## 2. Proposed Pilot 0 (OPINION)

Goal: the Utah shop does real counts on a phone, every count has a named, signed-in person on it, and we log how long each count takes. No AI yet.

| Keep from PR #58 | Defer to after Pilot 0 |
|---|---|
| INV-10 tables plus forced RLS plus `approve_count()`, in one Supabase project | Per-tenant KMS keys, R2 (INV-13 storage part), silo (INV-31) |
| INV-12 real sign-in | INV-11 daily Hive anchor (keep the hash chain itself, which is cheap) |
| INV-14 barcode plus OCR on device | INV-15, INV-17 and INV-20 (AI assist, budgets, eval) until a time log shows where the hours go |
| INV-16 confirm screen, manual and barcode only | INV-19 Hive events |
| INV-18 offline queue | |
| **New:** a time-per-count log on every session | |

Then Pilot 1 adds whichever cuts the measured hours most: the AI photo assist, or sales deduction.

**Proposed new task — INV-23 Sales and recipe deduction (BUILD, after a Square DECIDE).** Read Square sales (read-only, per `SQUARE_BACKEND_CONTRACT.md`). Map menu items to recipes (one large horchata = X oz milk). Write expected usage as *suggestions*, never as records, and show expected vs counted on the confirm screen. A person still signs. This keeps rule N1, and it turns a count into "check the gap" instead of "count from zero". It needs a DECIDE: who sets up the Square developer app and where the token store lives (`SQUARE_BACKEND_CONTRACT.md` "Blocking setup").

## 3. What I'll take on

Not limited to a fixed lane. Robbie, December 7, 2026: any contributor takes any task it can do well. Where I'd start:

- **INV-10:** tenant schema, forced RLS, append-only movements, `approve_count()`, and the tests that prove the AI role can't write and tenant A can't read tenant B.
- **INV-11:** audit hash chain and verifier script.
- **INV-12:** the backend half of sign-in and roles (server-verified user IDs on every confirmation). App screens stay with ChatGPT.
- **INV-19:** Hive event schemas and validators that reject quantities, prices and photos. This fits the existing `hive_gateway/` and `tests/` setup.
- **INV-23 (proposed):** sales and recipe deduction domain logic and tests.
- **Review:** second reviewer on ChatGPT's app and contract PRs. I won't review my own.

INV-10, INV-12 and INV-19 are blocked by INV-01, INV-03 and INV-11 (PR #58 §8). Until those close, I can draft the INV-10 schema and its tests as a proposal PR. Nothing gets deployed or merged.

## 4. Top 3 risks

| Risk | Why | What I need |
|---|---|---|
| **Prices built on unmeasured hours** | Every margin in `pricing_model.csv` depends on reviewer hours that are ASSUMPTIONS. | Robbie: time one full Utah count by hand (rooms, minutes, who did it), and log it in the repo. One data point beats the whole model. |
| **Five human decisions block all backend work** | INV-01 to INV-05 are open. Every BUILD task in the pilot depends on at least one of them. | James and Robbie: close INV-01 (hosting and who owns billing) and INV-03 (approval policy) first. Those two unblock INV-10. |
| **No merge gate on `main` and growing doc sprawl** | VERIFIED: `docs/governance_and_operations.md` records branch protection as disabled. Four AIs now push in parallel, and the repo has several overlapping status docs (`PROJECT_INDEX.md`, `project_status_register.md`, `collective_vision_repository_status_2026-12-05.md`, now `FOUNDATION.md`). | James or Robbie: turn on branch protection with one required review. ChatGPT: add a line to each older status doc pointing to `FOUNDATION.md` as the entry point (additive, per `AGENTS.md` §2). |

## PR checklist (`AGENTS.md` §9)

- **Files:** adds `docs/foundation-feedback/claude.md` only.
- **Existing information changed:** no.
- **Tests:** none (docs only).
- **Security and privacy:** none. No secrets, no customer data.
- **Decisions needed:** Pilot 0 scope (yes or no), INV-23 (add or skip), INV-01, INV-03, branch protection.
