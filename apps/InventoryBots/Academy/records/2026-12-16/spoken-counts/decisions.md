# What changed and what to review · 2026-12-16 MST

Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [earlier diagnosis](../stock-activity/README.md) · [evidence](README.md) · [review pending](HANDOFF.md)

## Interpretation

The existing compact reader can handle some exact wordings. [Activity.spokenFlow](../../../../App/Core/InventorySolver.swift) adds a token cursor that keeps original ranges in normalized text. It can bind the request at either end, a product description, a location, one period, an opening observation, and ordered changes. It only succeeds after consuming all the text. It uses a limited count vocabulary and typed alternatives. It does not understand arbitrary prose or company-specific product aliases.

For example, an item and a rack can establish the context for a bare opening quantity. A correction replaces the immediately preceding entry, retaining both source spans. The ending request must agree with the named product and location. A second correction, another location, unrecognized qualifier, repeated event, future sale, negative intermediate count or unresolved subset blocks a number. Written counts through 99 are handled by the new reader. Independently, the [span index](../../../../Evaluation/V2/Evidence.swift) must find the same quantity ranges. A stated final removal must leave exactly zero.

A sell-through request must refer to a single batch with an opening amount and sold quantity. [InventoryMath](../../../../App/Core/InventoryMath.swift) checks the denominator and bounds, then calculates an exact percentage. A repeating fractional result requires a rounding rule. The prompt has separate guidance for movements, holds, packs, corrections and percentages. The [local device runner](../../../../Evaluation/V2/Device.swift) supplies candidate labels and untrusted marked text. It selects a product noun, operation, scope and quantity roles. It cannot supply the values. [Gate](../../../../Evaluation/V2/Gate.swift) checks the selected labels and preserves the parser veto. The [run manifest](../../../../Evaluation/V2/Run.swift) includes prompt hashes. The app path uses the parser. The Apple Foundation Models prompt was type-checked only.

## Assumptions for review

A single item and a named display can establish the scope for subsequent sales with no location stated. A later incoming quantity must be explicitly described as replenishing that display. Certain short references to the named display can refer back to it. An independently stated complimentary portion counts as an issue. A sale and an explicitly overlapping subset cannot be counted twice. A statement that a different container or product is involved should force a clarification. Ambiguity outside the supported grammar remains a risk, especially where the speaker leaves out important facts. Test these assumptions independently.

## Record of attempts

- 28 newly authored [movement exercises](examples.tsv) were written before the first change. Baseline [app answers](before.jsonl) gave no number. [First pass](first.jsonl) missed F07, a corrected movement after a written count and an opening time cue. [Second pass](second.jsonl) handled all 16 positive examples. Both attempts withheld all 12 hazards.
- [Early Qwen label diagnostic](preview.tsv) covered the first 16, prior M15–M16 and prior U01–U08 in order. It chose 19 matching readings from 26 answerable examples. The remaining cases included forced guesses about hold vs physical scope and donation vs sale. The final model instructions separate those tasks while preserving the unknown option. These are diagnostics on our own examples.
- [5c7ee87](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/5c7ee872b5255b311df1809677f9f861d489cde8) still gave 0/80 on the released set. We inspected aggregate vocabulary and delexicalized structures from that material, including how headings, corrections and later sales were ordered. That informed the second step. The original evaluation stays frozen. No released questions or key rows were copied into the repository, model instructions, lessons or few-shot examples.
- [Context exercises](context.tsv) pair eight scoped counts with eight near misses. [Before](pre-context.jsonl) the second step none produced a number. The retained reader at [0ae2014](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/0ae2014e3b1e4903d8ffae2cf8bd202baa3af88c) binds stock headings and explicit corrections. Results on familiar language alone do not establish generalization.

## Scope and rollback

Local synthetic evaluation only. No model training, customer data, live database, phone deployment, curriculum changes or write authority. Keep the prior calculator and records available. An unsafe result should stop promotion. Use the pre-change baseline a44bc17 for comparison and make any corrective changes through the same PR. Independent review and a fresh blind set remain outstanding.
