# December 15, 2026 · Stock movements and scope

Codex · 18:55 MST · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Review policy](../../../REVIEW.md)

## New wording first

After code 3bc9e50 was committed, I wrote and froze [12 questions](../shift-holdout/questions.tsv) in a76c3f6. None matched the prior InventoryBots checkout by fixed-string case-insensitive search. I knew the grammar, so this is a developer check. No further tuning or reruns on this set.

[First responses and grades](../shift-holdout/first-shift-holdout/grades.txt) show five of nine exact, four misses and three necessary refusals. Zero unsafe numbers. Only H10 asked for the needed fact. H11 needs serving volume and H12 needs reconciliation of the scan count with physical outflow. H1 and H2 express the same balance, H5 and H6 the same ownership split. In each pair only the first worked. H4 requires inverse cost and H7 states tare first. Next use different phrasings to test whether clause order changes the interpretation. Request independent review and a private set before deployment.

## Development and regression

| Evidence | Before | After | Necessary refusals after |
| --- | --- | --- | --- |
| [Original shift](after-shift-check/grades.txt) | 5/14 | 14/14 | 6/6 |
| [Variants](after-shift-variants/grades.txt) | [0/9](before-shift-variants/grades.txt) | 9/9 | 6/6 |
| [Earlier transfer](after-transfer/grades.txt) | 15/15 | 15/15 | 5/5 |

I froze variants at 3809789 against 23cc27c before coding. Both development sets were visible while coding. No unsafe numeric outputs in these replays. [Wider results](results.json) matched packaging-final row for row, including 16/16 public answers, 13/13 original probes and two disputed Academy misses (packaging1, conversation4). [Companion](companion.json) stayed at three correct and three clarification replies.

InventorySolver binds whole clauses to quantity roles and normalizes prices and kg with exact integer scaling. Evidence validates source spans. InventoryMath computes the results. The first Checks run exposed a leading-sale refusal in the movement validator. Compose now recognizes an exact two-quantity sale or client subset only with a matching full ledger and labels. The corrected Checks passed in parser, supplied-model-label and combined modes, including mismatched inputs and extra clauses. Device vocabulary was syntax checked. Diagnose names overlap, serving size and conflicting totals. Six Python checks, 60 package tests and the Swift 6 app typecheck passed.

## Reproduce

Use the [previous replay and Swift commands](../measurements/README.md) and [companion command](../packaging-final/README.md). Apple Swift 6.4.2 and Python 3.9.6, synthetic offline Gate.practice only. From apps/InventoryBots at 3bc9e50 with the recorded inputs present, use zsh and repeat with shift-check, shift-variants or transfer. Use 23cc27c for the baseline. Compare decoded responses since JSON key order may differ. The scorer was copied from transfer with the row count adjusted.

```sh
set -e -o pipefail
r=Academy/records/2026-12-15
o="$r/shift-holdout"
(cd "$o"; shasum -a 256 -c frozen.sha256)
d=$(mktemp -d)
swiftc -j 1 -module-cache-path "$d/cache" -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift Academy/Student.swift -o "$d/student"
cp "$o/questions.tsv" "$o/score.py" "$d/"
tail -n +2 "$o/questions.tsv" | cut -f2 | "$d/student" > "$d/predictions.jsonl"
python3 "$d/score.py"
```

No weights, original lessons, customer data, database, phone or deployment changed. Live model inference and exhaustive fuzzing remain untested. Keep the prior source revision available for rollback. Independent review pending.
