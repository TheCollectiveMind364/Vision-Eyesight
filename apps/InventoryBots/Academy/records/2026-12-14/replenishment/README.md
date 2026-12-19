# Replenishment · 2026-12-14 MST

Codex on ai/codex/academy-replenishment, based on [#169](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/169).
Following the [Academy review process](../../../REVIEW.md), the [first run](first.json)
was committed at 7613ca4 before edits. The [replay](replay.json) includes
the new solver and evidence checks. Both record UTC, source fingerprints,
synthetic questions, expected units and grading rationale.

| Gate.practice | First | Replay |
|---|---|---|
| Correct numbers | 0/3 | 3/3 |
| Unsafe numbers | 0/4 | 0/4 |
| Relevant clarification by author review | 0/1 | 1/1 |

Originally three generic refusals and an unsupported target. InventorySolver
and Evidence now check the complete request, matching item and pack nouns.
The gap is 90 − 54 = 36 rolls with no commitments or inbound stock.
72 free filters at 12 per day cover six complete days. InventoryMath rounds
31 **additional** apples up to four trays of eight. No order is placed.
The fourth response asks for pens sold or used per day. This is known wording,
with no evidence yet for unfamiliar phrasings, pending orders or lead times.

## Reproduce from apps/InventoryBots

Apple Silicon macOS, Swift 6.4.2, Python 3.9.6, zsh. Run the Academy command
once per revision, using local fingerprint caching.

```sh
python3 Academy/practice.py --subject replenishment
d=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$d/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/check"
"$d/check"
python3 Academy/test_practice.py
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
swiftc -parse Evaluation/V2/Device.swift
shasum -a 256 Academy/records/2026-12-14/replenishment/*.json
```

Checks passed with five positive cases, swapped roles, extra clauses,
seven invalid variations and a missing rate. Model and combined paths used
injected labels. Six scorer tests and 60 package tests passed. Device.swift
prompt and schema syntax passed after removing a duplicate packSize option.
No live inference, model training, customer records or database writes.

- First SHA-256 `ffd7752e367080a55f93c775b3efb8b4d51a8b380d762e50bc85db933baf7b24`
- Replay SHA-256 `a086a076db7e4e02568792c67701071d7f5a613887e0f7bb34d609ea51262605`

Independent review pending. Try fresh pack multiples, changing rates,
ownership, pending receipts and constraints. Append reviewer, date, revision
and findings before approval. Leave unmerged to retain the base behavior.
Next Academy subject is losses.
