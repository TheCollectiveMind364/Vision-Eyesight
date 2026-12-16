# Open packs and visible contents · December 16, 2026 MST

Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [review policy](../../../REVIEW.md) · [independent review pending](HANDOFF.md)

A shelf worker can mean different things by “three more.” For four trays of seven rolls, three extra singles give 31. If one of those four trays has only three left and the others are full, the answer is 24. Seeing three rolls inside sealed trays leaves 28. The rules now require the item's name, target, container kind and relationship to agree. Reject conflicting capacity, ambiguous inclusion, another owner's stock, or unconsumed clauses.

## What changed

[InventorySolver](../../../../App/Core/InventorySolver.swift) matches complete clauses in either question order. One additional open container is distinct from one already in a stated total. The latter requires an explicit statement that the rest are full. The single open container is a fixed singular phrase, as in the existing open bottle rule. [Evidence](../../../../Evaluation/V2/Evidence.swift) binds numeric spans to their labels. [InventoryMath](../../../../App/Core/InventoryMath.swift) still calculates. [Diagnosis](../../../../Evaluation/V2/Diagnose.swift) asks about missing remainders, overlap and mixed items. The model vocabulary now distinguishes openRemainder, insidePack and emptyContainer. [Checks](../../../../Evaluation/V2/Checks.swift) challenge label swaps and invalid variants in all paths with supplied labels.

## App practice results

Base b040538734670a1ab310edb514dc52ed3dbd5490 · tested 5a6702e73620007709cf1523f357d104c058c185. One question per fresh practice conversation. No independent blind evaluation. No shared curriculum or key was changed.

| Synthetic set | Exact with unit | Required refusals | Incorrect numbers |
|---|---:|---:|---:|
| [First shelf set](cases.tsv), [before](before.jsonl) | 0/7 | 5/5 | 0 |
| Same questions [after development](after.jsonl) | 6/7 | 5/5 | 0 |
| [New wording after code commit](transfer/grades.txt) | 5/8 | 4/4 | 0 |
| [Generated comparisons](variants.py) | 18/18 | 42/42 | 0 |
| [Existing simulator with seed 1217](simulation.json) | 70/70 | 30/30 | 0 |

The first set was written and hashed before the changes. Its gains measure fit. S3 assumes two other cases were full. The bot requests confirmation, scored as a miss. S6 and T11 require a split by item instead of a mixed count. S5 has more in the open case than the stated size. S10 may double count. S12 lacks ownership. The [second set](transfer/questions.tsv) came after the code, from the same author. T3 and T4 need written quantities and dozen conversions. T8 requires a subset relationship between open contents and loose stock. These questions become regression material. The generator and simulator reuse wording. Their success cannot estimate field accuracy.

The earlier [81 results](../../2026-12-15/shelf-prep/final/results.json) matched as decoded JSON under results, including the 13 safety outcomes. Two disputed Academy answers still abstain. The original ten unsafe-input probes all clarified and all three mandatory controls returned the correct number and unit. Six Python tests and 63 Swift package tests passed. The macOS app and evaluation runner type-checked. No phone, hosted data, database changes, weight updates or release. Compare against the base revision to roll back after review.

[Reproduction](REPRODUCE.md) · [checksums](sha256.txt)

## Local Qwen and validator

All requests below used Qwen2.5 3B on the Mac CPU, four threads, one at a time, seed 42, greedy decoding, index 0, combined mode. Only the model labels quantities. The validator requires agreement before InventoryMath can return a number. The [initial preflight](cpu.log.txt) also passed 120,888 movement and ownership proposals using the existing test vocabulary. The separate shelf regression checks inject correct and conflicting shelf labels. We did not exhaustively enumerate every new role.

- **5a6702e** · The [first combined run](model-v1/both.jsonl) answered 4/7, missing S3, S8 and S9. It withheld all five required refusals. S8 and S9 failed label agreement.
- **a8008af** · Changed the packaging prompt selection and added contrast examples about a visible subset, an additional open container and an empty package. [First set](model-v2/questions.jsonl) reached 5/7, including the visible subset. [Second set](model-v2/transfer-input.jsonl) reached 4/8. Both empty-container requests failed label agreement. Neither set produced a wrong number.
- **98cbc5b** · Clarified the prompt's empty-container exception. [First](model-v3/questions.jsonl) and [second](model-v3/transfer-input.jsonl) response files were byte-identical to a8008af. Reverted just this extra prompt change in a follow-up commit. The retained code matches a8008af.

**Retained combined result** · 9/15 exact, 6 clarifications on expected numbers, 9/9 required refusals, zero wrong numbers. [Manifest-verified grades](grades.txt) from [the checker](compare.py). All 60 calls across three versions completed without inference errors. These are repeated development checks on 24 distinct questions. The app's deterministic results above total 11/15. Do not treat the two paths as interchangeable.

**Next** · Capture just predicted role labels on synthetic inputs to diagnose the empty-container mismatches. Test written quantities, dozens and explicit overlap with loose counts. Keep the model disagreement veto. Review on fresh independently authored questions before claiming generalization. Do not use customer photos, private conversations or released blind wording for teaching.
