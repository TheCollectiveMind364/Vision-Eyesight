# Inventory costs · 2026-12-15 MST

Codex · ai/codex/academy-cost · base [#172](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/172)
· [Review process](../../../REVIEW.md)

[Baseline](first.json) saved in ff29f65 before changes and [replay](replay.json)
contain source fingerprints, UTC timestamps, synthetic inputs, expected units
and feedback. Gate.practice improved from 0/3 to 3/3 on known calculations.
Neither run produced an unsafe number across the four questions. Author review
found the one generic clarification now asks for the amount paid per bolt.

- Stock cost is 24 tags × 15 cents = 360 cents.
- Purchase cost per lemon is 900 cents ÷ 30 = 30 cents.
- Waste costs 4 bagels × 65 cents = 260 cents.
- A selling price alone gives no acquisition cost.

InventorySolver and Evidence bind the entire request, item and monetary basis.
InventoryMath accepts whole cent inputs and whole counts up to one million
per input. Exact terminating unit costs can contain fractional cents. Repeating
fractions require rounding guidance. Taxes, freight, mixed currencies, discounts
and multiple lots are outside this lesson. No accounting entries are written.

## Reproduce from apps/InventoryBots

Apple Silicon macOS, Swift 6.4.2, Python 3.9.6, zsh. Run once per revision.
Local Swift caches were reused.

```sh
python3 Academy/practice.py --subject cost
d=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$d/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/costcheck"
"$d/costcheck"
swiftc -parse Evaluation/V2/Device.swift
python3 Academy/test_practice.py
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
shasum -a 256 Academy/records/2026-12-15/cost/*.json
```

Checks passed including four controls, swapped roles, extra clauses, eight
invalid variations and misleading retail labels. Six scorer tests and 60
package tests passed. Device syntax checked only. Model and combined paths
used injected labels. No live Qwen, training, customer data or database writes.

- First `8e2071854e8560694bd50ea92f4aea5610e38620425b6e7061453cbad0d62071`
- Replay `5e8e7f9a25bc40b384d5c7dadb340eef3c57ea580e836cab45ad57529e8d0f57`

Independent review pending. Probe unfamiliar wording, free items, discounts,
pack versus individual prices and purchase versus resale amounts. Append
reviewer, date, revision and findings before approval. Leave unmerged to
retain the previous solver. Next subject is ambiguity.
