# Industry practice · December 15, 2026 MST

Codex · ai/codex/academy-industry · base [#171](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/171)
· [Review process](../../../REVIEW.md)

[Baseline](first.json) saved in 9b12e78 before edits and [replay](replay.json)
include source fingerprints, UTC timestamps, synthetic inputs and feedback.
Gate.practice improved from 2/3 to 3/3 on known calculations. Neither run
gave an unsafe number on the four exercises. Author review found the one
clarification improved from generic to asking for empty tray weight in grams.

| Industry | Decision rule | Replay |
|---|---|---|
| Warehouse | Restore the overlap after deducting allocated and blocked stock | 92 − 17 − 8 + 2 = 69 pickable units |
| Restaurant | Add measured open stock once to full bottle volume | 7 × 500 + 180 = 3,680 mL |
| Grocery | Deduct the same empty container in the same unit | Ask for tare before deducting it from 740 g |
| Convenience | Count separate locations once for one item | 13 + 26 = 39 cans |

InventorySolver and Evidence now check complete requests for two locations
and a single produce container. The first two rows already worked. The
new logic treats “more” as additional stock in these bounded forms.
Comparative wording, mixed units, multiple containers and location transfers
are outside these rules. Device adds label guidance.

## Reproduction from apps/InventoryBots

Apple Silicon macOS, Swift 6.4.2 and Python 3.9.6, zsh. A local Swift build
cache was reused. A fresh directory also works for these commands.

```sh
python3 Academy/practice.py --subject industry
d=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$d/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/industrycheck"
"$d/industrycheck"
swiftc -parse Evaluation/V2/Device.swift
python3 Academy/test_practice.py
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
shasum -a 256 Academy/records/2026-12-15/industry/*.json
```

Checks passed including four positive cases, swapped roles, ten refusal
variants and a missing tare question. Six scorer tests and 60 Swift package
tests passed. Device syntax checked only. Model and combined checks used
injected labels. No live inference, training, customer data or database writes.

- First `44290b1935070e7e3325944c11ba0071c438cd5339dd4cb791f6cab977c0c6c5`
- Replay `2ee4d4aad96dbee2455c3bc69aecb52f9a02320d666d1434acd8a18b2a552274`

Independent review pending. Test unfamiliar phrasing, especially comparative
counts, shared back stock and scales already set to zero. Append reviewer,
date, revision and evidence before approval. Leave unmerged to retain the
previous solver. Next Academy subject is cost.
