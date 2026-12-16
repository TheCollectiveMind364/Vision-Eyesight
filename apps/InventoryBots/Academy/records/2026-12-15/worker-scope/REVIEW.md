# Company isolation experiment · December 15, 2026 MST

Codex · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · ai/codex/academy-natural-language · base 96b73ea40db58c145c06833173192b7f4c80fe2b · [review policy](../../../REVIEW.md)

**Real company data remains blocked.** The [original diagnostic](../architecture/REVIEW.md) found that the local count_assist role could see both companies. [Paused proposal #99](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/99) suggested restrictive policies. This experiment uses a separate lab-only transaction setting to test that idea. It neither runs the proposed migration nor changes app permissions.

## Reproduce from the repo root

Node 26.14.0 and Lab's locked PGlite 0.6.3, one in-memory database, one connection, eight synthetic jobs. Install Lab dependencies with npm ci there if missing. No hosted connection, inference or customer records.

```sh
node apps/InventoryBots/Lab/lab.mjs
node apps/InventoryBots/Academy/records/2026-12-15/worker-scope/check.cjs
```

Existing Lab showed 14 and 7 units for the respective users, no stock for the third user and none after revocation. The [new check](check.cjs) first requires the unsafe baseline to reproduce. A future baseline fix must be verified separately before retiring that assertion. It then simulates restrictive row policies on two reads and three draft insert paths. Both companies have barcode 007. Valid jobs should see only their own products and suggestions and insert only their own suggestions, count sessions and lines. Absent, empty, malformed and unknown assignments must see and write nothing. Check again after commit and rollback on the same connection. Each trial insert is rolled back.

First run [output](results.txt) · 16/16 read comparisons passed, 6/6 expected inserts accepted, 42/42 prohibited inserts rejected by row security. No retries. No changes to posted stock after seeding. Closing the database discards the experiment. Only documentation, discovery links and this local record were added.

SHA-256
```
7705e2f580590f92437ba1d9c0694fa2841248cb209aa3e76bf6519d060472ea  check.cjs
b2db73bf2531cc3159fbdcfd4a7e83a99d6b8f80adff909200cd78c94c476710  results.txt
```

Independent review pending · [review request, limitations and next step](HANDOFF.md).
