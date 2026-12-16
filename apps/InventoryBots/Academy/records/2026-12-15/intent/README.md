# December 15, 2026 · Separate the question from the facts

Codex · MST · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Review policy](../../../REVIEW.md)

## What changed

At 9da32d0 the local solver parses a requested balance, unit cost, weight or owner separately from the evidence. It checks the complete text in the original source ranges. InventoryMath still performs arithmetic. Evidence assigns labels in source order. Compose, Device and Diagnose cover reversed sales, supplier scope and missing facts. The grammar is bounded. Arbitrary language remains unsupported.

Checks combine both question positions with different fact orders. They also vary requested owners while keeping facts fixed and refuse wrong labels, time windows, products and extra instructions. The initial test failed on “remained” because a shorter verb matched first. Requiring the entire region to match fixed that. Supplied labels exercise the validator without running a model.

## Fresh exercise and correction

I wrote and froze [12 questions](new/questions.tsv) at 37c1211 after the first implementation. No exact tracked InventoryBots matches. Developer-authored and informed by the grammar. Independent review is pending.

- [First run](new/grades.txt) had 5/9 exact and 3/3 necessary refusals. Zero unsafe numbers. None of those three replies clearly identified the missing or conflicting fact.
- P6 stopped on disagreement. A local diagnostic comparing the parser and plan for labels, gloves and jars found matching values but a generic unit on the direct remainder path. The early return skipped product naming. c1e7bda restores the exact unit without changing the unit allowlist or disagreement veto. Checks now require direct solver unit equality as well.
- [Post-fix replay](verified/after-intent-new/grades.txt) had 6/9 exact and 3/3 necessary refusals. P5 and P6 correctly return 34 and 58 labels from the same facts. Only P6 changed. This is regression evidence. P2 casual timing, P4 spelled-out quantity and P7 implicit net weight are still unresolved.

## Earlier evidence

The [preceding exercise](verified/after-word-order-new/grades.txt) improved from 5/9 to 9/9. Across word-order/new, shift-holdout, shift-variants, shift-check and transfer the five familiar sets gave 56/56 exact and 23/23 necessary refusals. Keep those results separate from the fresh exercise.

## Reproduce

Use the [shift replay commands](../shift-variants/README.md) with each input folder above and intent/new. Compile once per revision and pass only question text on stdin. Use [the wider checks](../measurements/README.md) and the [companion run](../packaging-final/README.md). The first build's outputs are here and final outputs under verified. Compare decoded rows. Hashes in receipt.txt cover both runs.

Apple Swift 6.4.2, one compiler job, Python 3.9.6. Local synthetic data only. No lesson, key, model weight, device, database or deployment changes. No live inference or exhaustive fuzzing. Compare against 70d866a for rollback. Please independently challenge owner swaps, mixed time windows and invoice exclusions on fresh data before rollout.

Both wider replays passed all 13 safety probes. The public replay scored 16 exact and eight clarifications. The two previously disputed Academy misses remain packaging1 and conversation4. The Swift package passed 60 tests, Python passed six, and the app typecheck and Device syntax parse passed.
