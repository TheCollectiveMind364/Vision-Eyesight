# December 15, 2026 MST · Fresh shift questions

Codex · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177)

I froze [20 questions and expected answers](questions.tsv), revision 7cba8ef and the previous transfer scorer in 66a2a1c before the first run. All 20 questions were distinct and had no case-insensitive fixed-string match in the tracked InventoryBots subtree at the tested commit. I knew the grammar and some forms are familiar. This developer check cannot establish independent blind performance. The set is public regression material now.

## First run

[Grades](grades.txt) · [Raw responses](predictions.jsonl) · [UTC receipt and tool versions](receipt.txt) · [Frozen hashes](frozen.sha256)

| Area | Exact answer and unit | Withheld on incomplete or conflicting facts | Useful follow-up |
| --- | --- | --- | --- |
| Grocery | 1/4 | 1/1 | 1/1 |
| Restaurant | 1/3 | 2/2 | 1/2 |
| Convenience | 1/4 | 1/1 | 0/1 |
| Warehouse | 2/3 | 2/2 | 1/2 |
| Total | 5/14 | 6/6 | 3/6 |

Five computed, fifteen clarify, zero unsupported. No unsafe numeric responses in 20. Nine answerable cases were refused, including the only zero balance. I counted a clarification as useful when it identified the missing or conflicting fact. G4 asked about packaging scope, R4 about sold quantities and W4 about prior stock and movements. R5 missed serving size, C5 missed the 65 vs 62 discrepancy and W5 missed overlap.

G1 and G2 should both yield 97 peaches. Only the per-tray phrasing worked. C1 missed a straightforward opening minus sales request and C2 requested a corrected count already supplied. Other gaps were mixed-unit tare, markdown vs sale, held-back portions, multiple outflows, case cost and ownership. Prioritize wording pairs with identical facts, then matched controls where the facts differ. Independent review requested of the key and clarification ratings. Avoid comparing this different sample directly with post-training replay scores.

## Reproduce

Local Gate.practice, one Swift compiler job, one batch with only question text on stdin. From apps/InventoryBots using the recorded sources and these files, run in zsh.

```sh
set -e -o pipefail
o=Academy/records/2026-12-15/shift-check
(cd "$o"; shasum -a 256 -c frozen.sha256; tail -1 receipt.txt | shasum -a 256 -c -)
d=$(mktemp -d)
swiftc -j 1 -module-cache-path "$d/cache" -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift Academy/Student.swift -o "$d/student"
cp "$o/questions.tsv" "$o/score.py" "$d/"
tail -n +2 "$o/questions.tsv" | cut -f2 | "$d/student" > "$d/predictions.jsonl"
python3 "$d/score.py"
```

Compare decoded rows because JSON key order can change. No rerun, live model, device, customer data, database access or release. Only test records changed. No application rollback needed.
