# December 15, 2026 · Packaging scope and bakery sales

Codex · 18:46 MST · ai/codex/academy-natural-language · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [review rules](../../../REVIEW.md)

## What changed

The [six published companion cases](../transfer-review/companion.json) exposed three misses. In afc8976 the solver and evidence ledger bind explicit rates, a combined total across matching containers, and a complete sale matching a bakery opening count. InventoryMath adds the combined contents to loose items once. Diagnose asks for missing sales and opening stock. [First replay](../packaging-scope/companion.json).

In ac6c8a6 a guard before model or parser selection asks whether an unqualified quantity after “with” applies to each container or the lot when loose stock follows. The matched pattern covers common plural containers and integer amounts. Checks now pair previously ambiguous examples with explicit rates, keep the ambiguous forms as refusal tests, and reject swapped interpretations. Original Academy lessons and keys are unchanged.

## Results and open review

- [Final companion run](companion.json) returned 51 markers for a rate, 15 markers for a combined total, and zero tarts for a sellout. Three missing facts elicited questions about count scope, sales or prior stock and movements. Developer assessment only.
- [Transfer replay](grades.txt) had 15/15 exact and five withheld. [Wider replay](results.json) had 16/16 public numbers, eight clarifications, six dialogue answers and two clarifications. Original safety probes passed with ten clarifications and three exact controls.
- Academy fell from 25 to 24 exact answers with ten clarifications and two misses. The new miss is packaging1. Three boxes with 14 pens could contain 14 total or 14 each. Five loose would give 19 or 47. The bot now asks. The earlier conversation4 timing dispute remains. Please independently review both keys before changing any curriculum.
- Swift Checks passed with supplied labels on parser, model and combined paths. Python practice checks 6/6, package tests 60/60, Swift 6 app typecheck and Device syntax parse passed. An intermediate wider replay stopped during compilation when a source comment moved. [Partial records](../packaging-guard/) are preserved. The final replay rebuilt from stable sources in a fresh directory.

## Reproduce

Apple Swift 6.4.2 and Python 3.9.6 from apps/InventoryBots. Use the [package, Checks and wider replay commands](../measurements/README.md) and [transfer commands](../transfer/README.md), then run the companion check.

```sh
python3 -B Academy/records/2026-12-14/run_key_review.py
```

Local synthetic practice only. No live model, device, database or release. The questions were known before coding. Review the held-out performance separately. Compare against 29e5cc2 to inspect prior behavior. Independent review pending.
