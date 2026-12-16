# Concurrent company lookups · December 15, 2026 MST

Codex · ai/codex/academy-natural-language · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [previous queued test](../stores/REVIEW.md)

[Reproduction](../../../../Lab/README.md) · [independent review pending](HANDOFF.md). Run the Inventory bot isolation lab on this branch or use python3 parallel.py from Lab on disposable Linux. This is a functional test with four PostgreSQL sessions and synthetic seed data. No models, customer data or live database. The test creates its own private socket and ephemeral cluster. Exit closes sessions, stops the cluster and discards its temporary files. The existing workflow also checks a separate disposable PostgREST service.

The Mac sandbox denied native shared memory. Local npm test passed the baseline and explicitly skipped parallel SQL. GitHub declined a new workflow file due to token scope. Used the existing lab via manual dispatch. [First run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49720421863) failed before any parallel tests at c51f41d because the runner lacked the assumed PostgreSQL 16 binary path. Added discovery for installed versions 16+ and a Linux CI install fallback.

[Verified GitHub run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49720525294/job/153162732304) · 4316ad64ca7c853fa33e0f2fd69580cc66990957 · PostgreSQL 18.7 · psycopg2-binary 2.9.11 · [UTC log excerpts](results.txt) SHA-256 c02ba7e3efb50eafeac8c47e5160823e14333a1c72bf44c6474ff01b834f4183

All three concurrency scenarios passed. Four different database backends ran the observer, North, its duplicate and South. With barcode 007, North read 14 units and South returned 7 while the observer verified North's second redemption was blocked before and after South's lookup. On commit the duplicate was denied. On rollback only the waiting redemption succeeded. Swaps and subsequent replay failed in both rounds. Revoking North while its lookup waited denied the request while South still returned 7. Zero tickets remained. Five separate PostgREST checks passed.

This verifies overlapping authorization transactions, without testing model inference, production login or client caches. No rollout. No workflow file changed. To stop the added check, restore the Lab test command to node lab.mjs after review.
