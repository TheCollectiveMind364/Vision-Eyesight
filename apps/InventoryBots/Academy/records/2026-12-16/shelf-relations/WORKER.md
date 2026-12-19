# Worker access review · December 16, 2026 MST

Codex · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [review requested](HANDOFF.md) · [local log](worker-results.txt)

Claude flagged broad worker policies in [0001](../../../../../../inventory_service/migrations/0001_tenant_core.sql) and [0002](../../../../../../inventory_service/migrations/0002_count_drafts.sql). His inspection covered a14c893. I reproduced the unassigned worker reading catalog rows in a fresh synthetic database. The 106 earlier assertions all passed with that gap. I did not check the state of any hosted database.

## Candidate change

[0003](../../../../../../inventory_service/migrations/0003_worker_scope.sql) makes a dedicated database login the unit of authorization. The existing count_assist group continues to grant limited capabilities. A trusted administrator must bind each dedicated login to a single company. The binding stores the login name and PostgreSQL role OID. Deleting a binding revokes its access. A renamed role or a replacement with the old name and a different OID fails closed.

The mapping uses the original session identity, which PostgreSQL distinguishes from the current role in [session information](https://www.postgresql.org/docs/current/functions-info.html). Changing the active group, request claims or the app's tenant setting cannot select the company. The group can read only its own tenant ID. It cannot manage assignments. Neither keys nor connections are provisioned here.

Four restrictive policies limit products, suggestions, count sessions and draft lines. PostgreSQL combines applicable restrictive policies with AND and fires BEFORE triggers ahead of the write policy check. See [CREATE POLICY](https://www.postgresql.org/docs/current/sql-createpolicy.html). An early trigger denies a foreign draft line before the existing privileged trigger checks its references. An unregistered worker cannot read catalog rows or create a draft. Existing human review, stock posting, audit and grant rules remain in place.

## Test scope

- [Tenant core](../../../../../../inventory_service/tests/test_01_tenant_core.sql) and [draft tests](../../../../../../inventory_service/tests/test_02_count_drafts.sql) retain their assertions. The worker fixtures now use distinct synthetic session logins, explicitly restoring the disposable cluster administrator after each block.
- [New SQL tests](../../../../../../inventory_service/tests/test_03_worker_scope.sql) cover matching barcodes, separate companies, inherited and active group access, changed request claims, wrong-company products and suggestions, draft writes, mismatched or nonexistent draft references, an authorized draft, removal and rename.
- The first local adapter grouped a historical rollback with earlier setup and broke the audit assertion. Splitting the transaction boundary restored the baseline. I switched assertion counting from notices to result fields after a zero count. The initial new fixture lacked the required SKU. After supplying the same SKU to both companies, the baseline failed the first unbound read assertion as expected. PGlite kept the simulated login on RESET SESSION AUTHORIZATION, so fixture tests explicitly switch back to postgres. These corrections affect the tests only.
- Local verification used Node 26.14.0 and the existing InventoryBots Lab dependency PGlite 0.6.3 in memory. With the migration applied, the original 106 assertions and the 24 worker assertions passed. The separate Lab scripts verified the revoked user, 27 denials, 50 mismatched contexts denied, 50 correct replies and no remaining tickets. PGlite serialized execution. Native PostgreSQL and real concurrent sessions require separate evidence.

From the repository root, with the Lab dependency installed, the following commands use disposable memory only.

~~~sh
set -e
(
  cd inventory_service
  node ../apps/InventoryBots/Academy/records/2026-12-16/shelf-relations/pglite.mjs .
)
(
  cd apps/InventoryBots/Lab
  node lab.mjs
  node authorization.mjs
  node stores.mjs
)
~~~

## Deployment stays blocked

This change is a candidate for review. A shared login remains unbound by design. Production needs trusted job routing, separate restricted login credentials and connection pools per company, revocation, rotation and independent denial tests through the actual connector. A routing bug that selects another company's valid credentials still requires host protection. The worker boundary is per company. It does not assign individual store permissions. Review the host generation change on A → B → A, same-name companies, local archives and report storage separately.

Keep existing migrations intact. To withdraw an unshipped candidate revert the implementation commits on the feature branch. If ever deployed, stop affected workers and revoke bindings until a replacement has passed review. Removing these protections in a running system would restore the original broad worker access.
