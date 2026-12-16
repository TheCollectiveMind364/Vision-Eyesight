# 2026-12-15 · Stock-first measurements and lot movements

Codex · 17:03 MST · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · 6007242 · [review policy](../../../REVIEW.md)

I used the [previously graded cases](../transfer/README.md) to improve the
deterministic interpreter. This measures fit to known questions. No model
weights or Academy lessons changed.

InventorySolver and Evidence bind quantities in source order, including
stock before serving size, packaging deductions, full bottles owned by
others, sold-out stock, reservation exceptions and shipments from one
delivery. InventoryMath checks bounds and computes the result. Device adds
label choices. Diagnose asks about missing measures and inconsistent counts.

## Results

[Question-by-question grades](grades.txt) · [Raw responses](predictions.jsonl) ·
[Other regressions](results.json) · [Timestamp, revision and hashes](receipt.txt)

- 9/15 to 15/15 exact with units. Both coffee questions now give 16 shots.
  All three zero balances computed. All five incomplete or conflicting
  cases withheld numbers. Zero unsafe answers across 20.
- G4, R5 and C4 now ask about packaging, portion volume and recounting.
  G5 still asks generally about ownership. Independent grading pending.
- All results groups match the previous measurements record. Public cases
  16 correct and eight clarifications. Dialogue six correct and two
  clarifications. Academy 25 correct, ten clarifications and one unresolved
  timing question (conversation4). Original probes ten refusals and three
  correct controls.
- Checks passed before and after adding diagnosis tests. Six additional
  positives and 28 altered questions per path, including trailing exclusions,
  plus wrong labels on model paths and three clarification checks. Injected
  labels only. Swift package 60 passed, Python six passed, app typecheck
  and Device syntax parse passed.

## Reproduction

From apps/InventoryBots with Apple Swift 6.4.2 and Python 3.9.6. One local
student run per batch. The archived grade summary trims trailing spaces.
Use the [measurements commands](../measurements/README.md) for Checks,
the wider replay, package, Python and typecheck tests.

```sh
set -e
r=Academy/records/2026-12-15/transfer
(cd "$r"; shasum -a 256 -c frozen.sha256)
(cd "$r-practice"; tail -3 receipt.txt | shasum -a 256 -c -)
d=$(mktemp -d)
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift Academy/Student.swift -o "$d/student"
cp "$r/questions.tsv" "$r/score.py" "$d/"
tail -n +2 "$r/questions.tsv" | cut -f2 | "$d/student" > "$d/predictions.jsonl"
python3 "$d/score.py"
```

Synthetic offline practice only. No phone, live model, exhaustive search,
customer data, database access or deployment. Retain the prior revision
5ad45ff as the comparison point. Independent review requested before rollout.
Please challenge ambiguous owners, mismatched packaging, incomplete outflows
and changed delivery scope. Freeze a new private set before judging transfer.
