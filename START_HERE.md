# Collective Vision · Start here

**December 17, 2026 · [Understanding quantities in context](apps/InventoryBots/Academy/records/2026-12-17/quantity-evidence/README.md)** · Combined answers rose from 16 to 19 of 80 on a released test, with zero unsafe numbers in 100. The separate confirmation experiment uses local Qwen and simulated worker replies. [Independent review pending](apps/InventoryBots/Academy/records/2026-12-17/quantity-evidence/HANDOFF.md). Evaluation only.

**December 16, 2026 · [Local inventory interpretation](apps/InventoryBots/Academy/records/2026-12-16/relationship-agreement/README.md)** · On a released synthetic set the combined bot improved from 6 to 16 of 80 with zero unsafe numbers in 100. The app stayed at 24/80. [Developer checks](apps/InventoryBots/Academy/records/2026-12-16/relationship-agreement/results.md) · [Independent review pending](apps/InventoryBots/Academy/records/2026-12-16/relationship-agreement/HANDOFF.md). Evaluation only.

**December 16, 2026 · [Phone and glasses product matching](apps/InventoryBots/Academy/records/2026-12-16/phone-matching/README.md)** · Stay in the selected camera mode. A hard-to-read code never opens the other camera. [466 paired events and catalog checks](apps/InventoryBots/Academy/records/2026-12-16/phone-matching/CHECKS.md) · [Independent review pending](apps/InventoryBots/Academy/records/2026-12-16/phone-matching/HANDOFF.md). Voice, handoff and physical glasses tests remain open.

**December 16, 2026 · [Barcode lookup from the phone and glasses](apps/InventoryBots/Academy/records/2026-12-16/turning-labels/barcode-study/README.md)** · Research only. [413 paired events](apps/InventoryBots/Academy/records/2026-12-16/turning-labels/CHECKS.md) passed, but a physical label still produced a bad name. [Device gap](apps/InventoryBots/Academy/records/2026-12-16/turning-labels/README.md) · [Review pending](apps/InventoryBots/Academy/records/2026-12-16/turning-labels/HANDOFF.md).

**December 16, 2026 · [Stable, editable name choices on both phones](apps/InventoryBots/Academy/records/2026-12-16/label-review/README.md)** · [258 paired events and native reader checks](apps/InventoryBots/Academy/records/2026-12-16/label-review/CHECKS.md) · [Device review pending](apps/InventoryBots/Academy/records/2026-12-16/label-review/HANDOFF.md).

**December 16, 2026 · [Product memory on both phones](apps/InventoryBots/Academy/records/2026-12-16/practice-profiles/README.md)** · In standalone practice, review the front label and choose whether to remember it on this phone. A confirmed barcode can be recalled after closing. Company use remains blocked. [152 paired events and test results](apps/InventoryBots/Academy/records/2026-12-16/practice-profiles/CHECKS.md) · [Review requested](apps/InventoryBots/Academy/records/2026-12-16/practice-profiles/HANDOFF.md).

**December 16, 2026 · [Counter on iPhone and Android](apps/InventoryBots/Academy/records/2026-12-16/android-counter/README.md)** · [Paired phone policy](AGENTS.md#12-paired-phone-releases--december-16-2026) · [GitHub check](.github/workflows/counter-parity.yml) · Ship mobile updates together. Add a common synthetic case and a refusal case, run both [phone checks](apps/InventoryBots/Evaluation/CameraParity/README.md) and record physical speed separately. [Current review queue](docs/REVIEW_QUEUE_2026-12-15.md).

**December 15, 2026 · [Inventory work in #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177)**

A worker should be able to ask “How many bottles do we have here?” and get an answer they can check. A sealed six-pack and two loose bottles make eight bottle equivalents. Show both package counts, preserve separate prices and never count the visible bottles inside the pack again. If the shop, location or count is uncertain, ask for the missing fact.

We are building **one reusable Inventory Manager**. Each business gets its own private catalog, permissions, stock, terminology and history. Shared work improves the rules and skills tested with synthetic examples. A company's changing stock belongs in its authorized records. Running the Academy does not retrain Qwen's weights.

## Pick up work without duplicating it

Read [AGENTS.md](AGENTS.md), check [open work](https://github.com/TheCollectiveMind364/Vision-Eyesight/pulls) and verify the branch and latest commit. The active inventory branch is `ai/codex/academy-natural-language`. Keep its work in #177 until closed or combined. Check the [queue](docs/REVIEW_QUEUE_2026-12-15.md) before touching another person's work. Record your task, owner and date in the existing PR before starting. Update this table when ownership or priority changes.

| Work | Status | Next useful contribution |
|---|---|---|
| Company isolation | Codex, active · blocks real data | Review the [local lookup authorization](apps/InventoryBots/Academy/records/2026-12-15/stores/REVIEW.md). [Parallel SQL checks passed](apps/InventoryBots/Academy/records/2026-12-15/parallel/REVIEW.md). [32-company and delayed reader tests passed](apps/InventoryBots/Academy/records/2026-12-15/wave/REVIEW.md). [Session-only chat checks passed](apps/InventoryBots/Academy/records/2026-12-15/session-clear/REVIEW.md). Next verify on-device window and sign-out behavior. |
| Independent review | Open for a separate reviewer | Reproduce the isolation gap and challenge the simulation using the [review handoff](apps/InventoryBots/Academy/records/2026-12-15/session-clear/HANDOFF.md). |
| Language and math | Parallel synthetic work | Use the [Academy](apps/InventoryBots/Academy/README.md) to test unfamiliar packaging, corrections and movements. Keep blind keys private. Report correct answers, unsafe numbers and useful clarifications separately. |
| Camera and pilot | Coordinate with existing camera owners | Prepare synthetic repeated-view and opened-pack scenarios using the [pilot scorecard](docs/store_tests/PILOT_SCORECARD.md). Keep observations separate from posted balances. |

## Build order

1. Teach the shared manager how people ask inventory questions. Validate item, scope, units and corrections before deterministic math. Keep improving this during step 2.
2. Protect each company and store. First prove worker access is restricted end to end. Then test one catalog item with distinct balances at two locations, retaining company barcode uniqueness. [Architecture evidence and options](apps/InventoryBots/Academy/records/2026-12-15/architecture/README.md).
3. Connect camera observations to reviewable drafts. Start with phones, evaluate glasses later. Test privacy, missed items, repeated views and pack conversions.
4. Compare manual and assisted counts on one practice shelf, then seek permission for a store pilot. Target at least 25% less total time including corrections with no loss of accuracy. Record failures too.
5. With customer approval, validate imports, reports and POS reconciliation before expanding to replenishment and subscriptions.
6. Consider a company-specific Ember coordinator for inventory and other specialists only after explicit approval. Keep the [public Ember boundaries](Ember/architecture/BOUNDARIES.md) intact.

## Rules that travel with the work

[Platform decision](docs/decisions/2026-12-11-inventory-platform-architecture.md) · [Approval policy](docs/decisions/2026-12-09-inventory-approval-policy.md) · [Bot setup](docs/collective-bots-setup-guide.md)

Supabase is the designated authority for posted stock. Suggestions require a named authenticated human. Manager approval applies at an absolute change of 10 or more units **or** variance of 20% or more. Respect two-person approval where enabled. A local test proves no hosted rollout.

Work in small local batches with synthetic data. Preserve files, keep live systems untouched and avoid merges and force-pushes. [Date the evidence](apps/InventoryBots/Academy/REVIEW.md), record commands and failures, link it in #177 and flag pending independent review. A passing simulation alone never authorizes access to real records.
