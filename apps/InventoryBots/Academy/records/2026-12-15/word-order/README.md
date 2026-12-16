# December 15, 2026 · Word order and stock scope

Codex · MST · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Review policy](../../../REVIEW.md)

## Fresh exercise

I committed the code at 2c9c6e2, then wrote [12 questions](new/questions.tsv) with no exact match in the tracked InventoryBots checkout. Frozen at 37d4278 before scoring. I knew the grammar. This small developer exercise tests wording boundaries and cannot estimate field performance. No changes to the bot after scoring.

[First grades](new/grades.txt) · [Raw output](new/predictions.jsonl) · [UTC receipt and hashes](receipt.txt)

Five of nine exact including the zero balance, four misses and three necessary refusals. All five numbers were correct. N2 put sales before opening, N4 used invoice language, N6 requested the supplier's remainder and N8 named the tare. N10 needs the delivery charge, N11 the customer share and N12 reconciliation of gross below tare. None of the three replies identified the exact issue. Please independently check the keys and these judgments.

The next experiment should separate evidence extraction from target selection and test swapped order and swapped owners on paired examples. Keep all scope, source span, unit and arithmetic checks. Use a separately authored private set before drawing conclusions about transfer.

## Regression evidence

- [Previous fresh set](after-shift-holdout/grades.txt) moved from 5/9 to 9/9. All three necessary refusals identified the relevant quantity or conflict.
- [Variants](after-shift-variants/grades.txt) 9/9, [shift](after-shift-check/grades.txt) 14/14, [transfer](after-transfer/grades.txt) 15/15. Across these four known sets 47 exact and 20 necessary refusals.
- [Wider replay](results.json) includes 13/13 original safety probes and the two unresolved Academy key issues packaging1 and conversation4. [Companion](companion.json) results remain separate.
- First Swift Checks failed because the parser veto returned a generic clarification before scan validation. Both paths now ask to reconcile actual outflow against scans and duplicates. Checks passed after that correction with supplied model labels, including swapped item and unit tests. Swift package 60 passed, Python six passed, Swift 6 app typecheck and Device syntax parse passed.

InventorySolver keeps source order for prices, tare and ownership. Evidence binds roles and units before InventoryMath runs. Compose recognizes the shorter sale clauses. Device adds vocabulary and Diagnose asks for serving volume. No live model inference, model weight updates, production writes, device tests or deployment. Compare to 34b82d7 for rollback. Independent review pending.

## Reproduce

Use the [previous instructions](../shift-variants/README.md) from apps/InventoryBots with code 2c9c6e2 and the saved input files. Set the input folder to Academy/records/2026-12-15/word-order/new for the new exercise. Reuse one compiled student for all five sets with fresh output directories. Use the earlier shift-holdout, shift-variants, shift-check and transfer inputs for the four replays. Python 3.9.6, Swift 6.4.2, one compiler job. No original keys or lessons changed.
