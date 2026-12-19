# Company isolation for counting workers · December 16, 2026 MST

Codex · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · ai/codex/academy-natural-language · [earlier PGlite review](../shelf-relations/WORKER.md) · [pending independent review](HANDOFF.md)

## What was verified

The [worker policy candidate](../../../../../../inventory_service/migrations/0003_worker_scope.sql) passed two different native PostgreSQL checks on synthetic databases. No production credentials, hosted inventory or live migrations were used. The original broad permissions in 0001 and 0002 are constrained by the restrictive policies in 0003 only where that migration has been applied. Nothing here establishes which policies exist on a deployed project.

| Evidence | Tested code | Result |
|---|---|---|
| [Database workflow](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49907763024/job/153812203767) · [excerpts](database.txt) | [15b515c](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/15b515cea8909946c38056ada217d0d150e79e05) | PostgreSQL 16.16, all 130 assertions passed. 75 tenant, 31 draft, 24 worker. Session authorization simulated multiple identities. |
| [Isolation workflow](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49908196058/job/153813771482) · [excerpts](sessions.txt) | [b8d0335](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/b8d0335e8f30bbb709094d89a0ab02dd67a63f55) | PostgreSQL 18.7, two actual worker logins and a third unbound login in the new test. Existing 32-company concurrent lookups, duplicate redemption, rollback and revocation checks passed. The separate PostgreSQL 16 PostgREST job service returned the expected two balances and three denials. |
| [Local memory run](memory.txt) | Same migration and offline JavaScript checks | Node and PGlite. North 14 and South 7. All 50 incorrect contexts denied and 50 expected lookups correct. These were serialized. |

## What the new test proves

The original lookup lab adds restrictive policies that deny all worker access. Testing only denial there could hide a broken binding. [parallel.py](../../../../Lab/parallel.py) now seeds a second disposable database with the inventory migrations and synthetic fixture, excluding the lookup lab's extra restrictions. [worker_scope.py](../../../../Lab/worker_scope.py) connects through the temporary private Unix socket as distinct non-superuser logins. Local trust authentication tests database identity and privileges. It does not exercise password handling.

- Same product name, SKU A7 and barcode 007. Each login sees its own product ID even after setting the other company's identifier and switching to the shared count_assist role.
- Two workers prepare suggestions of 21 and 22 and create separate drafts with lines. An observer confirms two distinct database backends have assigned transaction IDs while neither pending suggestion is visible to it. A barrier releases the transactions only after this check.
- After both commits each login sees exactly its own suggestion and product. Foreign suggestion, session and line writes fail in both directions with SQLSTATE 42501. Workers cannot read stock directly. The administrator checks both lines and confirms official stock remains 14 and 7.
- An unbound login gets no products or suggestions and cannot create suggestions or drafts. Removing a binding denies access on the next transaction using the same connection. The second worker still sees its own suggestion. Recreating that second login under its old name does not restore the previous binding.

## Limits and reproduction

The first local attempt on the Mac failed during PostgreSQL 16.16 initialization because the sandbox blocked shared memory. No server started. Native evidence above comes from the existing Linux workflows. Both were manually dispatched against this feature branch, without workflow changes. Review the [database workflow](../../../../../../.github/workflows/inventory-service.yml) and [lab workflow](../../../../../../.github/workflows/inventory-bots-lab.yml) for environment setup. Use the exact revisions above when comparing archived results.

From the repository root in an isolated Linux environment with PostgreSQL 16+, the PostgreSQL client, Python and psycopg2-binary 2.9.11 installed, run as a non-root user. The first command clears inherited configuration and starts a disposable cluster. The second clears PostgreSQL overrides and creates its own temporary cluster, including both databases. The last group uses only the Lab's existing in-memory dependency.

~~~bash
env -i PATH="$PATH" HOME="$HOME" LC_ALL=C bash inventory_service/tests/run_tests.sh
python3 apps/InventoryBots/Lab/parallel.py
(cd apps/InventoryBots/Lab && node lab.mjs && node authorization.mjs && node stores.mjs)
(cd apps/InventoryBots/Academy/records/2026-12-16/native-worker-checks && shasum -a 256 -c sha256.txt)
~~~

No capacity benchmark, real shop integration, production pool routing, active transaction cancellation or site-specific worker authorization was attempted. The 32-company test uses the separate ticket lookup path. Its result does not show 32 simultaneous AI workers. No language model ran in these checks. [The independent language evaluation](../stock-activity/README.md) remains separate.

Keep real data blocked pending independent review, tenant-aware job routing, credential lifecycle and end-to-end tests of the actual connector. A rollback of this test-only change would restore the prior Lab runner and retain all database restrictions. Do not remove protections from a running database.
