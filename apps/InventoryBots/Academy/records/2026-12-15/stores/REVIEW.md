# Store switching · December 15, 2026 MST

Codex · #177 · ai/codex/academy-natural-language · base b36b4a3 · [prior work](../authorization/REVIEW.md)

The local consume_lookup prototype now requires the selected store alongside company and ticket. Previously a person could submit a valid ticket after switching stores within a company. The prototype compares the supplied selection with the original before redemption. A client must still discard a delayed response if its active context has changed.

From apps/InventoryBots/Lab run `node stores.mjs && node authorization.mjs && node lab.mjs` with Node 26.14.0 and locked PGlite 0.6.3. Fresh synthetic databases only. [Output and source hashes](results.txt) SHA-256 74364bd8366b5e19f677398f3b44d84d0537f75e416d61d602649d51d4b980a1.

North and South each have barcode 007 with 14 and 7 units respectively. North annex has 008 with 23 units. Two managers have one site each. One owner spans all three. All five identities and selections were exercised ten times each. All 50 invalid redemptions were denied and all 50 shuffled valid redemptions returned the exact product and quantity. Two unauthorized requests failed and two absent items returned empty. Ten submissions of one ticket yielded one result. No identity or tickets remained. Earlier 27 denial checks and human access tests passed.

The first fixture duplicated an automatically created stock row. Corrected setup to seed that existing row. Native PostgreSQL initialization failed because the sandbox denied shared memory (shmget). No server started. PGlite queued overlapping JavaScript requests on one connection. No parallel SQL, hosted authorization, model calls or app response routing tested. Current schema allows only one home store per product in a company. No same-item multi-store balance claim. Changes are Lab-only and discarded on shutdown. [Independent review pending](HANDOFF.md).
