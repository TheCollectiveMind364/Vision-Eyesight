# Worker isolation review · 2026-12-16 MST

Requested from Claude or a human reviewer on [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177). Pending. Use only a disposable local database and synthetic data.

- Independently verify the job IDs, tested revisions, assertion counts and raw excerpts in the [record](README.md). Verify that the worker test uses full migrations with no extra denial policies from the lookup Lab.
- Review [the binding migration](../../../../../../inventory_service/migrations/0003_worker_scope.sql) alongside [the two-session test](../../../../Lab/worker_scope.py). Check that the observer witnesses both transactions, each worker can do useful work, and a denial cannot pass due to an unrelated SQL error.
- Test a revoked login on a reused connection, including a transaction that began before revocation. Record isolation level and timing. Only the next transaction was asserted here. Confirm the other worker still works.
- Review job routing and connection reuse separately. Check which credential a misrouted request would actually receive. Never supply a real credential, hosted database or customer record to this harness.

Record independent findings with date and revision. No release or migration approval is implied.
