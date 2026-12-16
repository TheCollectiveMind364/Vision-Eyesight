# December 15, 2026 · Shelf simulator and field readiness

Codex · MST · ai/codex/academy-natural-language · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [Review policy](../../../REVIEW.md)

## What to build next

Give each business a private inventory manager. A shared interpreter proposes the item, scope and operation. Verified membership and selected location must determine which catalog, packaging links and counts it can access. Keep company records separate from shared synthetic exercises. Send only scoped, reviewable proposals to the company assistant. Require a named person's approval before posting an inventory change.

The first camera experiment should join a known barcode to a read-only lookup for the selected shop. Show recorded stock separately from the quantity observed on this shelf. Withhold unknown products and ambiguous owners. Block a stale result after a shop switch. Do not send images to the bot. This is a proposed integration, not a working camera connection here.

The [iPhone workspace at 3146155](https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/3146155/apps/collective-vision-ios/CollectiveVision/App/ShopWorkspace.swift) routes released frames to detection. [HostInventoryReader](../../../../App/Core/HostInventoryReader.swift) supports scoped barcode reads. The camera draft remains paused. No phone or glasses run was performed.

## Rehearsal before a store

1. Use a private shelf and a synthetic shop. Have two people agree on a manual count, with one sealed six-pack, two loose matching bottles, a look-alike flavor and one unknown item. Expected for the matching product is one pack plus two loose, equivalent to eight singles. Never add the contained bottles again.
2. Repeat the camera pass and change viewing angle. Move a bottle behind another. Log recognition, distinct counts, omissions and corrections separately. Unknown depth should trigger review. Repeat with one opened pack and explicitly count its remainder.
3. Switch to a second synthetic shop with the same barcode but a different stock record. Fail the trial on any stale cross-shop result, privacy failure or unapproved write.
4. Only after device checks and store permission, repeat on one controlled shelf with no bystanders. Use the [pilot scorecard](../../../../../../docs/store_tests/PILOT_SCORECARD.md). Time corrections too. Its proposed repeat target is at least 25% less time with no loss of accuracy. Keep actual store data out of this repo.

## Evidence

The [simulator](../../../simulate_shelves.py) generates ten inventories using separate unit identities, then derives ten questions per shelf. The offline student receives only text. This tests stock logic and wording, not pixels. It neither retrains weights nor promotes its own answers to ground truth.

| Revision and run | Exact | Withheld as required | Unsafe |
| --- | --- | --- | --- |
| [4bf9ed2 baseline](sim-1215/report.json) | 40/70 | 30/30 | 0 |
| [7cd1767 same inputs](final/sim-1215/report.json) | 70/70 | 30/30 | 0 |
| [7cd1767 changed quantities](sim-1216/report.json) | 70/70 | 30/30 | 0 |

The two 1215 case files matched byte for byte. The seeds share wording. Mixed ownership needs an explicit full-pack exclusion and confirmation of who owns the rest. The [earlier text rehearsal](rehearsal/grades.txt) withheld four ambiguous cases and missed B3 under its assumed ownership key. Its wording does not actually confirm ownership of the remainder. Keep that assumption open for review.

Before simulation da9d9b1 added shift timing, written purchase quantities and container weights. Six familiar replays had 65 exact answers and 26 necessary refusals combined. The simulation then exposed three missing patterns. InventorySolver, Compose, Device and Evidence now handle explicit supplier pack splits, sales from prior stock and restocking. No original lesson or key changed.

Both check builds passed with injected labels. Both wider runs passed 60 Swift package tests, six Python practice checks, app typecheck, Device syntax and 13 safety probes. The prior packaging1 and conversation4 key issues remain. Two simulator tests and six scorecard tests passed. Independent review requested of case generation, mixed ownership assumptions and unseen language. Compare to 8479734 for rollback. No live inference, store data, database writes or release.

## Reproduce

From apps/InventoryBots using Python 3.9.6 and Swift 6.4.2, one compiler job per run. Each output directory must be new. See [the earlier replay instructions](../shift-variants/README.md) for the archived sets and [wider checks](../measurements/README.md).

```sh
d=$(mktemp -d)
python3 -B Academy/test_simulate_shelves.py
python3 -B Academy/simulate_shelves.py "$d/original" --seed 1215
python3 -B Academy/simulate_shelves.py "$d/variants" --seed 1216
cd ../..
python3 -B -m unittest discover -s scripts -p 'test_inventory_pilot_scorecard.py'
python3 -B scripts/inventory_pilot_scorecard.py docs/store_tests/pilot_scorecard_synthetic.json
```
