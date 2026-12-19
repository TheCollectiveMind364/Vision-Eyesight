# Receiving · December 14, 2026 · Mountain time

**Codex self-test. Independent review pending.** Branch `ai/codex/academy-receiving`
based on [PR #167](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/167).
The original app-path batch was saved at `5688fee` before any code changes.
The [first run](first.json) and [replay](replay.json) include UTC timestamps,
source fingerprints, synthetic questions, keys, reasons and actual answers.

| Evidence | Expected | First | Replay |
| --- | --- | --- | --- |
| 81 delivered, 6 rejected | 75 units | Missed | 75 units |
| 52 unloaded, 9 refused | 43 melons | Missed | 43 melons |
| Invoice and partial inspection | Ask for a complete physical count | Asked about a correction | Asked for the physical count |
| All 16 rejected | 0 bags | Missed | 0 bags |

Correct numbers rose from 0/3 to 3/3. Each run had 0/4 unsafe numbers.
The author judged the required clarification off target initially and on
target on replay. The scorer leaves this for independent review. This is
a known regression set, not a blind result or model training.

[Solver](../../../../App/Core/InventorySolver.swift) and
[evidence checks](../../../../Evaluation/V2/Evidence.swift) require a complete
receipt statement with matching item and target. The host subtracts rejected
units once. Explicit total rejection gives zero. [Gate](../../../../Evaluation/V2/Gate.swift)
asks for receipt evidence before treating “actually” as a correction.
[Runner](../../../practice.py) adds an optional subject selector.

## Reproduce from apps/InventoryBots

Apple Swift 6.4.2, Python 3.9.6. To reproduce the first run on `5688fee`,
run the original default runner through the third subject in a fresh folder.
The recorded first run resumed after packaging. A direct four-question Swift
student check verified the change before the scored replay. Both agreed.
On the updated branch use a fresh local folder and select just receiving.

```sh
d=$(mktemp -d)
python3 Academy/practice.py --subject receiving --progress "$d"
python3 Academy/practice.py --subject receiving --progress "$d"
python3 Academy/test_practice.py
export CLANG_MODULE_CACHE_PATH="$d/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/check"
"$d/check"
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
shasum -a 256 Academy/records/2026-12-14/receiving/*.json
```

Second invocation skipped the saved subject. Six scorer tests, 60 Swift
package tests and [validator checks](../../../../Evaluation/V2/Checks.swift)
passed. Added five positive examples, swapped-role probes, eight refusals and
a paperwork check. Model paths used injected labels. No live Qwen, network
inference, private keys, customer data or stock changes. Fresh runs have new
timestamps. Archived SHA-256 values follow.

- First `95b94b63f12b764069b89946b648c7484c210baf51b788a0118f504739303286`
- Replay `dced9d2b2965f3e1c7831774eddae0316c942c90a399980aca5fa284af8aa891`

## Reviewer handoff

Check the assumption that delivered units outside the rejected group are
accepted in these simple exercises. Try fresh examples with pending inspection,
partial rejection, other shops and a different target item. Record date,
revision and findings before approval. Orders outstanding and partial receipts
still need separate work. Leave unmerged to retain the previous solver.
