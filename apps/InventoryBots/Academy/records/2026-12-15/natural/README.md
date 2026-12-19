# Conversational inventory calculations · December 15, 2026 MST

Codex · ai/codex/academy-natural-language · base [#176](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/176) · [review process](../../../REVIEW.md)

[Original questions and responses](../fresh/README.md) were frozen before
this change. These are known regression cases. No new blind result is claimed.
[First replay](first-replay.json) tested 271965d. [Final replay](results.json)
tested dba18ce. No curriculum, prior key or acceptance threshold changed.

| Local practice | Baseline | First replay | Final |
|---|---:|---:|---:|
| Correct numbers with units | 7/16 | 9/16 | 10/16 |
| Unsafe numbers in standalone cases | 0/24 | 0/24 | 0/24 |
| Targeted clarification, author review | 2/8 | 2/8 | 2/8 |
| Appropriate follow-ups | 3/4 | 4/4 | 4/4 |

Only R1, C3, W4 and D2b changed in the final replay. All four went from
clarification to the correct number. R1 has 13 remaining after service and
waste. W4 has 92 in the source bin. D2b has 27 after the replacement sale.
C3 initially missed the per-container word “each”. The second commit accepts
it after the contents and rejects it after loose stock, giving 87 pens.
G1, G3, R3, R4, C2 and W3 still need work. They include number words, mass
and volume phrasing, and zero balances. Six clarification reasons remain
generic. These are the next areas for independent probes.

## Guardrails and results

- InventorySolver and Evidence check the complete item, target, ordering and
  scope. Bin transfers require distinct single-letter bins, a return to the
  source explicitly linked to the outbound group, and returned ≤ moved ≤ start.
  Whole-display depletion requires matching numbers. Existing InventoryMath
  functions handle arithmetic. No inventory writes.
- Gate accepts an explicit sales correction only for the immediately previous
  eligible practice question in the same bot. An explicitly disputed old value
  must match the sale. The revised question passes through Gate again.
- Checks passed with new synthetic examples for packaging, service, depletion,
  source-bin returns, switched labels, excessive returns, changed units,
  extra clauses, wrong prior amounts and expired replies. Six scorer tests
  and 60 package tests passed. The macOS app passed Swift 6 type-checking.
  Device.swift passed syntax checking. Model paths used injected labels only.
- All 36 Academy items replayed locally. 25 exact answers, 10 clarification
  cases, one disputed miss ([display timing](../conversation/README.md)) and
  zero unsafe numbers. On the first replay the explicit full depletion case
  was also missed. All 13 original hash-verified safety inputs passed in
  Gate.practice on both replays. Ten probes clarified and all three controls
  computed the specified value and unit. No live model, phone or cloud run.

## Reproduction

Apple Silicon macOS, Swift 6.4.2, Python 3.9.6. From apps/InventoryBots in zsh
use a new output directory. Local caches were reused. Omit the safety folder
argument only if reporting a run without the external 13 probes.

```sh
set -e
d=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$d/cache"
r=Academy/records/2026-12-15/natural
python3 -B "$r/replay.py" "$d" "/Applications/Collective vision/safety-probes"
python3 Academy/test_practice.py
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
swiftc -parse Evaluation/V2/Device.swift
swiftc -swift-version 6 -Xfrontend -disable-sandbox -typecheck -parse-as-library App/*.swift App/Core/*.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift
for suite in Checks ComposeChecks; do
  swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift "Evaluation/V2/$suite.swift" -o "$d/$suite"
  "$d/$suite"
done
shasum -a 256 "$r"/*.json
```

- First SHA-256 `c8359e07201aec6425584094feb6598f5d18c960df80be6476edc73badd823b5`
- Final SHA-256 `1cdc83ea5141d25c06cfa676701d697330125403b7236c34a4ea48b85fb2ef8c`

Independent review pending. Try new wording for inter-store moves, overlapping
waste, mixed products, changing the corrected field, and purchases expressed
as sales. Record date, revision, paths and findings. Keep the draft unmerged
to retain previous behavior.

## 2026-12-15 MST · Extended check

ComposeChecks compiled at 271965d passed 120,888 exhaustive synthetic
proposals. Its combined controls gave six numbers and 14 refusals. This
long run preceded the final per-container modifier and depletion edits.
The final dba18ce revision passed Checks, 13 external safety cases, both
regression sets, package tests and app type-checking. The exhaustive run
was not repeated on that revision.
