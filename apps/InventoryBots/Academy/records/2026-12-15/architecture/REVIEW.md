# Independent review requested · December 15, 2026 MST

Codex · ai/codex/academy-natural-language · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · code 68b06c2b0f1f3eafb6d9727d09ca64670ed137f6 · [review rules](../../../REVIEW.md)

Purpose: test whether one inventory implementation can return isolated answers across companies. Scope: this dated research record, offline diagnostic, result transcript, checksums and discovery links. The [setup guide](../../../../../../docs/collective-bots-setup-guide.md) SHA-256 was ec804a1e05f596171ad1fa883524b2be8b6f347d3eb32bb7c12f31bc22272867 on both bots-setup-guide (9c12caea) and #177 (68b06c2). Main was ec07dfe. No live credentials, data, hosted SQL, model calls, image capture or deployments.

## Reproduce locally

Run from repository root on macOS with the [lab dependency](../../../../Lab/README.md) installed. The test used Node 26.14.0, PGlite 0.6.3 and Swift 6.4.2. One sequential batch. The diagnostic creates a fresh in-memory database, uses the synthetic shim and fixtures, then discards it. No connection string is accepted.

```sh
d=apps/InventoryBots/Academy/records/2026-12-15/architecture
(cd "$d" && shasum -a 256 -c SHA256SUMS)
(cd apps/InventoryBots/Lab && node lab.mjs)
(cd apps/inventory-web && NODE_PATH="$PWD/../InventoryBots/Lab/node_modules" node tests/isolation.cjs)
bash tools/company-ember-lab/check.sh
work=$(mktemp -d)
(cd apps/InventoryBots && CLANG_MODULE_CACHE_PATH="$work/module" swift test -j 1 --disable-sandbox --scratch-path "$work/build" --filter 'HostInventoryTests|RecordedStockTests')
node "$d/check.cjs"
```

[Terminal transcript](results.txt) records UTC and outcomes. The user lab showed barcode 007 at 14 and 7 units in separate companies. A stranger and a revoked user saw nothing. The web preview isolated authenticated reads. All nine stubbed Swift tests passed. The company lab passed 29 synthetic checks, 51 simulated frame checks and 33 stock question checks. It gave eight versus fourteen units using different package definitions. These are fixtures, not camera performance claims.

**The last command returned 1.** The release expectation is zero unscoped worker visibility. Two companies were visible for the catalog check. The duplicate barcode constraint is reported separately and does not determine the exit status. Seeing two locations as North's manager confirms the fixture includes both. It does not test restricted staff access. An exit of 2 means the diagnostic could not finish. A zero exit would still require positive job tests, real authentication and independent review. No retries or migrations to existing systems.

## Handoff to an independent reviewer

- Reproduce in a fresh local lab. Verify that the worker, employee and public service are different identities. Confirm which roles are active in staging only under a separately authorized review.
- Require two companies sharing a barcode, two locations inside one company, one restricted employee and one multi-company employee. Test missing scope, allowed access, revocation, delayed replies after a switch, exports and reused sessions. Test reads and draft creation separately. No cross-company or unauthorized location output is acceptable.
- Verify the receipt of a suggestion cannot itself post stock. Test named confirmation, both approval thresholds, two-person separation, stale versions, duplicate submissions and reversal history.
- Test the shared release against private questions with unseen wording and owner swaps. Price dedicated infrastructure using measured usage and a customer's requirements before committing to it.

**Status:** pending independent review. Outstanding human decisions include location-level access rules, worker authorization and any future Ember connector. No permission or schema changes were made. Keep synthetic-only practice available. To stop this diagnostic, omit the standalone command. No runtime rollback is needed.
