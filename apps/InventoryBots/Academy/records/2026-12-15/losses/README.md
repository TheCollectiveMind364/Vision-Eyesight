# Inventory losses · 2026-12-15 MST

Codex · ai/codex/academy-losses · base [#170](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/170)
· [Review process](../../../REVIEW.md)

[Baseline](first.json) committed at 43c823f before edits and [replay](replay.json)
include source fingerprints, timestamps, synthetic questions, expected units
and explanations. Gate.practice improved from 1/3 to 3/3 on known calculations.
Neither run produced an unsafe number in four cases. Author review found the
one clarification improved from generic to requesting full store and back stock.

InventorySolver and Evidence require matching item names and complete clauses.
The pear balance remained 37. Served and discarded quantities must exhaust
the batch when the worker says “the last” (14 − 12 − 2 = 0 pies). A complete
count of 125 against 133 expected means eight units short. No cause is inferred.
Diagnose requests more evidence for a single display. The first replay build
failed because a regex helper was out of scope. Moving the check into diagnose
fixed compilation before scoring. Device adds vocabulary for served and shortage.

## Reproduction

Apple Silicon macOS, Swift 6.4.2 and Python 3.9.6, zsh from apps/InventoryBots.
Use a fresh directory or reuse a local Swift build cache as in this run.

```sh
python3 Academy/practice.py --subject losses
d=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$d/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/losscheck"
"$d/losscheck"
swiftc -parse Evaluation/V2/Device.swift
python3 Academy/test_practice.py
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
shasum -a 256 Academy/records/2026-12-15/losses/*.json
```

Validator checks passed including four controls, swapped roles, nine
adversarial variants and a partial count. Six scorer tests and 60 package
tests passed. Device syntax checked only. Model and combined checks used
injected labels. No live Qwen, training, private data or stock changes.

- First `ee01f8a22066d335f2cf2f2737e30f72672ccb029f082824b3355e3acdbdcbdf`
- Replay `d3d9eca0ce4cb7da63233f2398e89b6bdb8b559e383be880d40e2c721d809486`

Independent review pending. Try unfamiliar wording, overlapping waste,
multiple batches and partial counts. Append reviewer, date, revision and
evidence before approval. Leave unmerged to retain the previous behavior.
Next subject is industry.
