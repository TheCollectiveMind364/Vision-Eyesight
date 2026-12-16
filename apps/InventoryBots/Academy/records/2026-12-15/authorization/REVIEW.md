# Inventory lookup authorization · December 15, 2026 MST

Codex · ai/codex/academy-natural-language · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · base 212f920 · [previous experiment](../worker-scope/REVIEW.md)

Local prototype only. The authenticated human requests a barcode at a selected company and explicitly granted location. The server checks membership and locks the relevant rows on issue and consumption. Only the same person in that company may redeem the opaque ticket. Return the item ID and posted units to the authorized request. Never hand credentials or the ticket to a model. Missing products return no rows. Managers and owners only and a 30-second lifetime are conservative test choices pending approval.

Run from root with Node 26.14.0 and Lab's locked PGlite 0.6.3. Each command uses a fresh in-memory database and synthetic fixtures. No model calls.

```sh
node apps/InventoryBots/Lab/authorization.mjs
node apps/InventoryBots/Lab/lab.mjs
```

[Transcript and source hashes](results.txt) · SHA-256 5e061bb32585538b51a39074d9558983a880ddf91f4dac1c4a5544ad3511c1aa

First run passed 24 denial checks. An added restore-access test failed because a pending ticket revived. Membership changes now invalidate pending tickets, and removing a site grant cascades to tickets. Final run passed 27/27 expected denials, including three after restoration. Fresh requests worked after all three restorations. Both companies got only their seeded balances for barcode 007 (14 and 7 units). The worker saw neither products nor seeded suggestions. Existing human Lab passed separately.

No deployment. Closing Lab discards all changes. The isolated SQL disables direct worker access including draft creation. Existing app queries and migrations remain unchanged. Do not install this as a migration. The original worker gap remains outside this prototype. [Independent review pending](HANDOFF.md).
