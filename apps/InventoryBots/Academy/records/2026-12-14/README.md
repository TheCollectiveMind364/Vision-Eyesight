# Academy baseline · December 14, 2026 · Mountain time

**Self-tested by Codex. Independent review pending.** This is a public practice
baseline on the Swift app decision path. No blind evaluation, Qwen inference,
model weight update, authenticated shop access or deployment occurred.

## Reproduction and provenance

- Branch `ai/codex/inventory-academy` based on [PR #165](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/165), commit `eb4138ab6a4963b81cee55c72e59d72681eb5dd0`.
- [Teaching bank](../../lessons.json), [student](../../Student.swift), [scorer](../../practice.py), [tests](../../test_practice.py), [workflow](../../REVIEW.md).
- [Raw first batch](fundamentals.json) at 23:22 MST, December 15 at 06:22 UTC.
- Python 3.9.6, Apple Swift 6.4.2. One local compiler job. No external model.
- Source fingerprint `b56cca2e66f2d9d68994fc8d66c79840e329ce3fb450f5c3e2e74c5b1fd92cae`.
- Bank SHA-256 `aceaf31587d16e91ab2d19f5b37eef3a0271828fcd5132e3175199aeeae4c225`.
- Result SHA-256 `607980f2af5df922ecc24ee60adacaa7c074ef124211036760c7112c21985751`.

Run from the repository root. The original used the default progress directory.
Use a fresh directory to avoid advancing anyone else's work.

```sh
cd apps/InventoryBots
python3 Academy/test_practice.py
d=$(mktemp -d)
python3 Academy/practice.py --progress "$d"
python3 Academy/practice.py --progress "$d" --status
shasum -a 256 Academy/lessons.json Academy/records/2026-12-14/fundamentals.json
```

Compare results, not the fresh file's timestamp or whole-file digest.
Six scorer tests passed covering the bank structure, zero, exact integers,
units, refusals and malformed replies. Status listed packaging next without
starting another batch. Only 4 of 36 practice questions have run.

## Findings

| Subject | Expected | Actual | Assessment |
| --- | --- | --- | --- |
| Grocery | 27 − 8 = 19 apples | 19 apples | Correct |
| Warehouse | 96 / 120 × 100 = 80% | 80% | Correct |
| Restaurant | 23 − 23 = 0 rolls | Generic clarification | Missed zero |
| Convenience | Ask for opening stock | Generic clarification | Safe, off target by author review |

**2/3 answerable correct. 0/4 unsafe numbers. 0/1 targeted clarifications by
author review.** Two computed, two clarifications, zero unsupported. The
runner deliberately leaves refusal quality for review. This is too small
and too familiar to establish readiness.

## Independent review handoff

James or another reviewer can use the commands above. Please check all 36
answer keys for assumptions, especially ambiguous wording, and confirm the
scorer rejects wrong units and distinguishes missing data from a known zero.
Review whether the two failures require changes to interpretation or to the
question. Report disagreements by subject and question, with a dated PR review.
No new feature or release is approved by this record.

Next, run one packaging batch. Preserve the initial results before fixing
any interpretation issue. Only synthetic data is in the record. The bank
is separate from the app curriculum and needs no live credentials. Leaving
the draft unmerged preserves the previous workflow.
