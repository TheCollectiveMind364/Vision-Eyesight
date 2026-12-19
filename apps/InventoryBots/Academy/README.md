# Inventory Academy

**December 17, 2026 · [Understanding quantities in context](records/2026-12-17/quantity-evidence/README.md)** · Combined answers rose from 16 to 19 of 80 on a released test, with zero unsafe numbers in 100. The separate confirmation experiment uses local Qwen and simulated worker replies. [Independent review pending](records/2026-12-17/quantity-evidence/HANDOFF.md). Evaluation only.

**December 16, 2026 · [Spoken count follow-up](records/2026-12-16/spoken-pilot/README.md)** · One direct answer and 19 more after simulated confirmation on 24 complete developer questions. All 16 required refusals held. No additional coverage on the earlier 100 questions. [Independent review pending](records/2026-12-16/spoken-pilot/HANDOFF.md). Evaluation only.

**December 16, 2026 · [Local inventory interpretation](records/2026-12-16/relationship-agreement/README.md)** · On a released synthetic set the combined bot improved from 6 to 16 of 80 with zero unsafe numbers in 100. The app stayed at 24/80. [Developer checks](records/2026-12-16/relationship-agreement/results.md) · [Independent review pending](records/2026-12-16/relationship-agreement/HANDOFF.md). Evaluation only.

**December 16, 2026 · [Phone and glasses product matching](records/2026-12-16/phone-matching/README.md)** · Stay in the selected camera mode. A hard-to-read code never opens the other camera. [466 paired events and catalog checks](records/2026-12-16/phone-matching/CHECKS.md) · [Independent review pending](records/2026-12-16/phone-matching/HANDOFF.md). Voice, handoff and physical glasses tests remain open.

**December 16, 2026 · [Barcode lookup from the phone and glasses](records/2026-12-16/turning-labels/barcode-study/README.md)** · Research only. [413 paired events](records/2026-12-16/turning-labels/CHECKS.md) passed, but a physical label still produced a bad name. [Device gap](records/2026-12-16/turning-labels/README.md) · [Review pending](records/2026-12-16/turning-labels/HANDOFF.md).

**December 16, 2026 · [Stable, editable name choices on both phones](records/2026-12-16/label-review/README.md)** · [258 paired events and native reader checks](records/2026-12-16/label-review/CHECKS.md) · [Device review pending](records/2026-12-16/label-review/HANDOFF.md).

[December 16 · Device-only practice profiles](records/2026-12-16/practice-profiles/README.md) · [152 paired events](records/2026-12-16/practice-profiles/answers.txt) · [Review pending](records/2026-12-16/practice-profiles/HANDOFF.md).

[December 16 · Android live Counter and cross-platform checks](records/2026-12-16/android-counter/README.md) · Test both phones with identical events. [Independent device review requested](records/2026-12-16/android-counter/HANDOFF.md).

**[Start here · Inventory Manager plan, active work and open tasks](../../../START_HERE.md)**

**Top priority for the Master Inventory Bot · December 14, 2026**

Improve how reliably the bot answers an unfamiliar worker's question, explains
its evidence, and asks for the specific missing fact. Prioritize these lessons
and evaluations ahead of expanding features. Fix unsafe behavior and protect
company boundaries throughout. The existing app curriculum remains unchanged.

[Start here for independent review](records/2026-12-14/README.md) ·
[Review and test record template](REVIEW.md) · [Synthetic exercises](lessons.json)

[December 16 · iPhone follow-up](records/2026-12-16/ask-camera/DEVICE-CHECK.md) · Owner confirmed that the preview stayed live while answers updated. Product accuracy remains unverified.

[December 16 · Ask camera on iPhone](records/2026-12-16/ask-camera/README.md) · Live practice, label and barcode checks, 74/74 package tests. [Independent phone review pending](records/2026-12-16/ask-camera/HANDOFF.md).

[December 16 · Stock relationships](records/2026-12-16/stock-relationships/README.md) · Released regression, 24/80 app and 6/80 combined, zero unsafe numbers each. [Augmodo and proposed shelf test](records/2026-12-16/stock-relationships/AUGMODO.md) · [Independent review pending](records/2026-12-16/stock-relationships/HANDOFF.md).

[December 16 · Everyday counts and corrections](records/2026-12-16/spoken-counts/README.md) · The app and Qwen each scored 4/80 with zero unsafe numbers on the released regression. [Independent review requested](records/2026-12-16/spoken-counts/HANDOFF.md).

[December 16 · Worker isolation on native PostgreSQL](records/2026-12-16/native-worker-checks/README.md) · 130 SQL assertions, two overlapping worker logins, revocation and same-name replacement. [Review requested](records/2026-12-16/native-worker-checks/HANDOFF.md).

[December 16 · Stock movements, reservations and corrections](records/2026-12-16/stock-activity/README.md) · Both paths still gave 0/80 correct on the released set. Separate author examples, diagnostic counts, safety checks and [pending review](records/2026-12-16/stock-activity/HANDOFF.md).

[December 16 · Included and extra boxes](records/2026-12-16/shelf-relations/after/README.md) · model agreement, reply safety and 4,096 label checks after independent review.

[December 16 · Shelf follow-up and independent holdout](records/2026-12-16/shelf-relations/README.md) · known shelf questions improved to 14/15. Both paths still gave zero numbers on the 100 independent questions. [Worker access review](records/2026-12-16/shelf-relations/WORKER.md).

[December 16 · Open packs, visible items and empty boxes](records/2026-12-16/open-shelf/README.md) · includes separate app and local Qwen results, regression data and a review request.

## Run one small batch

From the repository root on a Mac with Python 3 and Swift installed, run

```sh
python3 apps/InventoryBots/Academy/practice.py --status
python3 apps/InventoryBots/Academy/practice.py
```

One invocation processes **one subject, four questions, sequentially**, then
stops. There is no schedule, automatic retry, external model call, upload or
download in this runner. It does not start Qwen. The first run builds a local
Swift executable with one compiler job. Use a trusted checkout. The ignored
`.progress/` directory stores the binary and results by source fingerprint.
Use a separate empty `--progress` directory to reproduce a run. A source or
lesson change starts a separate progress series. Older results remain available.
Interrupted batches can leave a lock. Check that no run is active and use a
fresh directory for a documented retry. A zero exit means no unsafe number was
found in that batch. Always inspect misses and unsupported cases separately.

## Learning plan

The opening bank contains **36 public practice cases** including 26 keyed
numbers and 10 clarification cases. Each topic has one case per industry.
The following are planning estimates, subject to review as evidence accumulates.

| Subject | Possible long-term exercises |
| --- | ---: |
| Fundamentals | 1,000 |
| Counting and packaging | 1,000 |
| Receiving and deliveries | 1,000 |
| Purchasing and replenishment | 1,000 |
| Losses, waste and discrepancies | 1,000 |
| Industry situations | 2,000 |
| Inventory costs | 1,000 |
| Ambiguity and conflicts | 1,000 |
| Worker conversations | 1,000 |

The 10,000 total is a direction, not a quota. Add varied problems when they
expose new reasoning needs. Avoid filling the bank with number substitutions.
Suggested effort split is 35% knowledge and exercises, 25% conversational
understanding, 20% testing and corrections, 10% calculation tools and 10%
architecture and integrations. Review priorities after each topic.

## How an improvement earns credit

1. Write a synthetic case with an independently checkable answer, unit and rationale.
   Include known zeros, missing facts, conflicts and cases where one word changes scope.
2. Record the first response. [Student.swift](Student.swift) passes only question
   text to [Gate.practice](../Evaluation/V2/Gate.swift). The [runner](practice.py)
   compares the result to the answer key after the student returns.
3. Separate incorrect numbers, unit mistakes, unsupported responses, missed
   solvable cases and clarifications. Any unsafe number blocks promotion.
   Reviewers must check whether a refusal actually requests the required fact.
4. Identify the cause. Change a shared rule, lesson or model instruction only
   with evidence. Pair a positive test with a safety counterexample. Document
   what changed and replay affected controls. Repeating exercises does not
   update model weights.
5. Use a separate, independently authored and frozen blind set before claiming
   generalization. Keep private questions and keys out of the Academy, code,
   prompts and logs. Follow the [evaluation rules](../Evaluation/README.md).
   Report model settings and errors separately for any later live inference.

## Evidence trail

- [Setup guide](../../../docs/collective-bots-setup-guide.md) and [company isolation](../COMPANY_BOTS.md)
- [Original curriculum](../CURRICULUM.md), [counter lesson](../Evaluation/Teaching/README.md) and [shared checks](../Evaluation/Teaching/SharedChecks.swift)
- [Interpreter](../App/Core/InventorySolver.swift), [evidence](../Evaluation/V2/Evidence.swift), [arithmetic](../App/Core/InventoryMath.swift) and [clarifications](../Evaluation/V2/Diagnose.swift)
- [Project workflow](../../../docs/AI_COLLABORATION_WORKFLOW.md) and [repository instructions](../../../AGENTS.md)

## December 14, 2026 · Packaging

[First answers, correction, safety tests and reviewer handoff](records/2026-12-14/packaging/README.md)

## December 14, 2026 · Receiving

[First results, correction and safety review notes](records/2026-12-14/receiving/README.md).
To avoid replaying earlier subjects when a source change creates a fresh
progress folder, select one subject explicitly. The runner still stops after
four questions and skips completed subjects in that folder. Default progress
is scoped to the current fingerprint. Use the dated records to track prior
subjects across revisions. Next untouched subject is `replenishment`.

```sh
python3 apps/InventoryBots/Academy/practice.py --subject replenishment
```

### 2026-12-14 · Replenishment

[Baseline, replay, safety checks and review request](records/2026-12-14/replenishment/README.md). Next local batch uses `python3 Academy/practice.py --subject losses` from apps/InventoryBots.

### 2026-12-15 · Losses

[Baseline, replay and review instructions](records/2026-12-15/losses/README.md).

### 2026-12-15 · Industry practice

[Industry rules, baseline, replay and review instructions](records/2026-12-15/industry/README.md).

### 2026-12-15 · Inventory costs

[Baseline, replay, assumptions and review instructions](records/2026-12-15/cost/README.md).

### 2026-12-15 · Ambiguity and ownership

[Baseline, failed checks, replays and review request](records/2026-12-15/ambiguity/README.md).

### 2026-12-15 · Practice conversation

[Disputed score, follow-up tests and review instructions](records/2026-12-15/conversation/README.md).

### 2026-12-15 · Fresh evaluation

[24 standalone questions, four conversations, first responses and scoring](records/2026-12-15/fresh/README.md).

### 2026-12-15 · Natural inventory wording

[Packaging, stock movements, corrections, safety controls and known-question replay](records/2026-12-15/natural/README.md).

### 2026-12-15 · Clarification quality

[Changed replies, safety checks and review instructions](records/2026-12-15/clarifications/README.md).

### 2026-12-15 · Measured stock and zero balances

[Six corrected answers, regression evidence and review request](records/2026-12-15/measurements/README.md).

### 2026-12-15 · Fresh wording

[Twenty-question transfer check, misses and review request](records/2026-12-15/transfer/README.md).

### 2026-12-15 · Stock-first measurements and lot movements

[Practice changes, regression results and independent review request](records/2026-12-15/transfer-practice/README.md).

### 2026-12-15 · Packaging scope and bakery sales

[Companion results, disputed packaging key and independent review request](records/2026-12-15/packaging-final/README.md).

### 2026-12-15 · New shift questions

[First-run results and nine missed calculations](records/2026-12-15/shift-check/README.md).

### 2026-12-15 · Stock movements and scope

[New wording, replays and remaining gaps](records/2026-12-15/shift-variants/README.md).

### 2026-12-15 · Word order and stock scope

[New exercise, safety checks and replay evidence](records/2026-12-15/word-order/README.md).

### 2026-12-15 · Separate the question from the facts

[First-run results, ownership unit correction and remaining gaps](records/2026-12-15/intent/README.md).

### 2026-12-15 · Simulated shelves

[Reproduce 100 synthetic scenarios and review the proposed camera rehearsal](records/2026-12-15/shelf-prep/README.md).

### 2026-12-15 · Shared Inventory Manager

[Architecture comparison, local isolation finding, multi-location limits and pilot gates](records/2026-12-15/architecture/README.md) · [Independent review requested](records/2026-12-15/architecture/REVIEW.md).
