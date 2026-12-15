# Packaging · December 14, 2026 · Mountain time

**Codex self-test. Independent review pending.** Branch
`ai/codex/academy-packaging` builds on [PR #166](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/166).
The original result was committed at `9058a7f` before editing the solver.
Each raw file includes UTC time, inputs, expected answers, rationale, output,
grade and source fingerprint. Local runs began at 23:24 MST.

| Public exercise | Expected | [First result](first.json) | [Replay](replay.json) |
| --- | --- | --- | --- |
| Pens | 3 × 14 + 5 = 47 | 47 pens | 47 pens |
| Napkins | 6 × 25 + 2 = 152 | 152 napkins | 152 napkins |
| Eggs | 4 × 18 + 9 = 81 | Generic clarification | 81 eggs |
| Partially full box | Ask for remainder and double counting | On target | On target |

Solvable accuracy changed from 2/3 to 3/3. Both runs had 0/4 unsafe numbers.
Clarification quality is the author's assessment. The runner leaves that
judgment pending. These are known practice cases and do not show blind accuracy.

[InventorySolver](../../../../App/Core/InventorySolver.swift) recognizes a
complete sentence stating how many of the same item are outside full or
sealed containers. [Gate](../../../../Evaluation/V2/Gate.swift) checks the
roles, source quantities, matching container and explicit target before
using existing pack arithmetic. Irregular singular target nouns are limited.
No changes to private questions, teaching keys or model weights.

## Reproduction

Use a clean checkout of the revision under review. Compare with `9058a7f`
in a separate checkout for the original results. Run each command separately
from apps/InventoryBots with Python 3.9.6 and Apple Swift 6.4.2 or compatible.

```sh
d=$(mktemp -d)
python3 Academy/practice.py --progress "$d"
python3 Academy/practice.py --progress "$d"
python3 Academy/practice.py --progress "$d" --status
export CLANG_MODULE_CACHE_PATH="$d/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/check"
"$d/check"
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
shasum -a 256 Academy/records/2026-12-14/packaging/*.json
```

The original run resumed after fundamentals. A changed fingerprint on replay
started with [fundamentals](fundamentals-replay.json) again. Same results as
[before](../README.md), including the missed zero and missing opening stock.
The second invocation ran packaging. Fresh timestamps change file hashes.

- First SHA-256 `ac972f57b8b39b786fc0eb3c8e974a67641cd47b45243a9a78c245e7654c2b38`
- Fundamentals replay `7fa5a7c8aef8b35e3a6048835de50a9f02d5027473b172732b31f42afff911bc`
- Packaging replay `fd6b88b95f05605232d72bf0e153bc4ec45cb3ca90578b0b52d0769d3d4ef5a4`

[Swift checks](../../../../Evaluation/V2/Checks.swift) passed including three
new positive cases, swapped roles and thirteen invalid variants. Model paths
used injected labels. All 60 package tests passed across 13 suites. No live
inference, deployment, stock changes, or customer data. Leave unmerged to
preserve the prior solver.

## Reviewer handoff

Review the new acceptance rule for incorrect additions, especially quantities
inside a pack, mixed ownership and incorrect target units. Test fresh wording
independently. Record the revision, reviewer, date and any counterexamples in
the PR. The next untouched subject is receiving.
