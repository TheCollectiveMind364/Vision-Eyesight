# Master Inventory Bot · development update

**December 16, 2026 · [Local inventory interpretation](Academy/records/2026-12-16/relationship-agreement/README.md)** · On a released synthetic set the combined bot improved from 6 to 16 of 80 with zero unsafe numbers in 100. The app stayed at 24/80. [Developer checks](Academy/records/2026-12-16/relationship-agreement/results.md) · [Independent review pending](Academy/records/2026-12-16/relationship-agreement/HANDOFF.md). Evaluation only.

**December 16, 2026 · [Phone and glasses product matching](Academy/records/2026-12-16/phone-matching/README.md)** · Stay in the selected camera mode. A hard-to-read code never opens the other camera. [466 paired events and catalog checks](Academy/records/2026-12-16/phone-matching/CHECKS.md) · [Independent review pending](Academy/records/2026-12-16/phone-matching/HANDOFF.md). Voice, handoff and physical glasses tests remain open.

**December 16, 2026 · [Barcode lookup from the phone and glasses](Academy/records/2026-12-16/turning-labels/barcode-study/README.md)** · Research only. [413 paired events](Academy/records/2026-12-16/turning-labels/CHECKS.md) passed, but a physical label still produced a bad name. [Device gap](Academy/records/2026-12-16/turning-labels/README.md) · [Review pending](Academy/records/2026-12-16/turning-labels/HANDOFF.md).

**December 16, 2026 · [Stable, editable name choices on both phones](Academy/records/2026-12-16/label-review/README.md)** · [258 paired events and native reader checks](Academy/records/2026-12-16/label-review/CHECKS.md) · [Device review pending](Academy/records/2026-12-16/label-review/HANDOFF.md).

**December 16, 2026 · [Remember on this phone](Academy/records/2026-12-16/practice-profiles/README.md)** · Counter can remember a human-reviewed practice profile after reopening. The session-only option is still available. [Current checks](Academy/records/2026-12-16/practice-profiles/CHECKS.md).

**December 16, 2026 · [Both phones](Academy/records/2026-12-16/android-counter/README.md)** · The live Counter session now has Android and iPhone implementations. [Shared 93-event check](Evaluation/CameraParity/README.md) · [Device comparison pending](Academy/records/2026-12-16/android-counter/HANDOFF.md).

**December 16, 2026 · [Live camera practice on iPhone](Academy/records/2026-12-16/ask-camera/README.md)** · Open **Ask camera** and hold one product steady. Counter reads the label and barcode as you turn it. A name you confirm lasts for this camera session. No inventory changes. [Device review checklist](Academy/records/2026-12-16/ask-camera/HANDOFF.md).

**Master Inventory Bot priority · December 14, 2026** — [Inventory Academy and review records](Academy/README.md). Focus on unfamiliar questions, correct units, safety and useful follow-ups before expanding features.

**December 14, 2026 · Prototype · Synthetic data only**

We are building one inventory assistant that can work across businesses. A shop should be able to ask a question in its own words, see how the answer was calculated, and correct a misunderstanding before anyone changes stock.

The main challenge is understanding unfamiliar wording. In the last independently scored result available for this update (run 7), the bot answered **0 of 28 answerable questions** and gave **0 unsafe numbers out of 40**. It asked for clarification on all 40. That is the earlier baseline. We need a fresh evaluation to measure the newer code.

## What works in the current branch

The [new shared check](Evaluation/Teaching/SharedChecks.swift) runs the app's inventory decision logic. Each pair includes a small change that should prevent a confident answer.

| Area | Verified result | When the bot withheld a number |
| --- | --- | --- |
| Retail | 7 cases × 8 + 3 loose = 59 cans | The same count was taken twice |
| Warehouse | 86 physical − 18 allocated − 7 blocked + 3 overlapping = 64 available | The overlap was unknown |
| Kitchen | 19 wraps − 19 sold = 0 wraps | The sale was for salads |
| Beverage | 6 × 500 mL + 125 mL = 3,125 mL | The open bottle had no measured remainder |

All eight checks passed locally. Three refusals still gave generic explanations. The test verifies withholding and exact answers with units. It does not grade the quality of the follow-up or run a language model.

In a separate local Qwen 2.5 3B check, the first version refused a valid compact unit like `700ml`. After a teaching example, the same four questions produced two correct answers and two safe clarifications with zero inference errors. This measures a known example, not general accuracy.

## Where the work lives

- [Bot prototype and demo](BOTS.md) and [company isolation design](COMPANY_BOTS.md)
- [Swift calculations](App/Core/InventoryMath.swift), [question interpretation](App/Core/InventorySolver.swift) and [validation](Evaluation/V2/Gate.swift)
- [Local model evaluation](Evaluation/V2/README.md) and [synthetic company isolation tests](Lab/README.md)
- [Web practice and staging setup](../inventory-web/README.md)

Qwen runs locally. Supabase staging holds the synthetic lessons, a model reference and the separate shop schema. The web preview does not run Qwen. Camera fill detection and automatic stock changes are outside this check. No customer data is needed.

## Review trail

Read the draft changes in dependency order. None of these links implies a merge or production release.

1. [#152 · Teaching lab](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/152)
2. [#153 · Web practice and isolated staging](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/153)
3. [#154 · Open containers](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/154)
4. [#155 · Measured volume and Qwen guidance](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/155)

## Priorities for the next month

1. Improve how the bot asks for missing facts. Check whether it names the specific conflict, such as overlapping stock reservations.
2. Expand natural wording across counts, receipts, sales, corrections and transfers. Keep ownership and shop boundaries explicit.
3. Measure unfamiliar questions separately from known exercises. Track correct answers, unsafe numbers, missed answers, targeted clarifications and inference errors.
4. Before a supervised pilot, verify two separate test shops with authenticated accounts, including revoked access. Require named human approval for consequential inventory changes.

The project is still in development. No one needs to take on a task to follow progress.

## Reproduce the quick check

From the repository root on a Mac with the Swift toolchain installed, run

```sh
bash apps/InventoryBots/Evaluation/Teaching/check-shared.sh
```

The script uses a temporary build directory and exits nonzero for a wrong number, wrong unit, missed answer or unsupported response. It requires no cloud account, API key, model download or phone.

## Follow-up update · December 14, 2026

The earlier eight-case result above is the baseline. The shared check now also
requires a specific phrase about the missing fact for each clarification. All
four answered cases still match the expected quantity and unit. All four
clarifications passed the new wording check. This measures known examples only.

The original 13 safety controls were replayed separately through Gate.practice.
All ten probes withheld numbers. The three controls returned 105 cans, 79 units
and 41 units. Remaining uncertainties now get more specific questions about
duplicates, allocation changes, usable returns, pack size or open stock.
No numeric paths were added. The next evaluation should measure both answer
coverage and follow-up quality on fresh wording.

## Pack counts and camera direction · December 14, 2026

The shared pack parser now checks 64 item nouns. Each gets one valid count,
one mixed-product question and one other-store question. All 192 app checks
passed. In a separate local Qwen run at `a477c8e`, six known questions returned
the correct numbers and units, and six withheld numbers. These examples were
used during development. They do not establish accuracy on unseen questions.

### Proposed inputs for the inventory bot

Support both Meta glasses and the iPhone's own camera. A worker should be able
to point either at a shelf, ask about it and review what was seen. This is a
design goal. The current Qwen interpreter reads text.

The [Meta adapter](../collective-vision-ios/CollectiveVision/Device/MetaGlassesAdapter.swift)
streams frames. The [detector](../collective-vision-ios/CollectiveVision/Count/RealInventoryDetector.swift)
takes a frame provider and uses local barcode and label recognition. A native
iPhone capture provider feeding this detector still needs verification or implementation.

1. Use one active source at a time. Process frames locally and stop capture on pause.
2. Follow the [observation contract](../../docs/inventory/PHYSICAL_OBJECT_OBSERVATION_CONTRACT.md).
   Associate physical items with product identities only when supported. A single
   barcode cannot establish a quantity. Keep uncertain observations for review.
3. Send the bot structured observations for the active shop, location and scan
   session. Keep visual estimates separate from recorded stock. Never pass raw
   camera text as instructions or use it to choose the shop.
4. On source changes, pause and reconcile overlapping views before adding counts.
   Repeated views of one item must count once. Two separate items with the same
   barcode must count twice. A sealed pack and its visible contents must not both
   contribute to the total.
5. Require human review before posting. Test the same shelf on both devices,
   including glare, hidden labels and interrupted streams. A lost feed means
   unknown quantity, never zero.

## Master Inventory Bot · standalone visual inventory lab

[Run the synthetic demonstration](../../tools/company-ember-lab/README.md) to see how a future company assistant could request a visible count from the specialists. The lab checks company boundaries, source changes, duplicate observations and sealed packs without connecting to a camera or customer account.

## Visible versus recorded inventory

The [company lab](../../tools/company-ember-lab/README.md#visible-versus-recorded-stock)
now distinguishes a current view from a location's recorded quantity and answers
a comparison question without declaring a shortage. Its 107 synthetic checks
include repeated views, camera changes, missing records and shop boundaries.


## Specialist and assistant roles

The Master Inventory Bot provides reusable counting, validation and inventory
reasoning. Each company has a separate authorized context. The master does
not have a combined view of company records. Ember would ask the specialist
a question and communicate its response to the worker.

The standalone lab now exercises structured requests as well as sample text.
Six additional checks cover direct requests and access restrictions. The lab
still uses fictional data and does not connect to Ember.
