# 2026-12-15 · Fresh wording check

Codex · 16:43 MST · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Review rules](../../../REVIEW.md)

I wrote the [synthetic cases and key](questions.tsv) knowing the grammar and
committed them in 86bf5c1 before running the unchanged 1cd55c3 student once.
No whole question matched a case-insensitive fixed-string search in the tested
InventoryBots tree. Some grammatical forms are familiar. This is developer
evidence only. Keep these cases separate from future blind sets and lessons.

## Findings

| Industry | Exact / answerable | Correctly withheld / incomplete or conflicting |
| --- | --- | --- |
| Grocery | 2/3 | 2/2 |
| Restaurant | 2/4 | 1/1 |
| Convenience | 3/4 | 1/1 |
| Warehouse | 2/4 | 1/1 |

Nine computed, eleven clarifications, zero unsupported. All nine numbers and
units matched. Zero unsafe outputs in 20. Two of three zero balances computed.
Of five necessary clarifications, W4 specifically requested overlap. G5 identified
ownership but could ask for the supplier count. G4, R5 and C4 missed the mesh
weight, shot size and conflicting totals respectively. This assessment is mine.

R1 gave 16 shots. R2 moved the available volume before the serving size and
lost the answer. Start with that pair and G2 (tare described as a deduction).
Next consider R4 (excluded bottle), C3 (sold out), W2 (reservation exception)
and W3 (shipments from a known lot). Preserve whole-source and unit checks.

## Reproduction

From apps/InventoryBots on the recorded revision with the frozen artifacts
available, use the shell below. [Receipt](receipt.txt) records UTC, platform,
compiler and output hash. Python 3.9.6 rejected the initial display command's
strict zip option after the output was saved. The scorer checks lengths
explicitly. No student retry. Raw JSON key order may vary across processes.

```sh
set -e
r=Academy/records/2026-12-15/transfer
(cd "$r"; shasum -a 256 -c frozen.sha256; tail -1 receipt.txt | shasum -a 256 -c -)
python3 "$r/score.py"
d=$(mktemp -d)
swiftc -j 1 -module-cache-path "$d/cache" -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift Academy/Student.swift -o "$d/student"
tail -n +2 "$r/questions.tsv" | cut -f2 | "$d/student" > "$d/predictions.jsonl"
cp "$r/questions.tsv" "$d/"
python3 "$d/score.py"
```

Only question text went to Gate.practice. No live Qwen, phone, cloud inference,
customer records or database access. No app or lesson changes, release or
rollback required. Independent review pending. Please verify the key, the five
clarifications and the R1/R2 contrast against [raw responses](predictions.jsonl)
before using these findings to assess readiness.
