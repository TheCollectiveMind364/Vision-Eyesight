# 32 companies and delayed responses · December 15, 2026 MST

Codex · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · ai/codex/academy-natural-language · [previous experiment](../parallel/REVIEW.md) · [UTC extracts and source hashes](results.txt) SHA-256 285f862d0d50001073613dcb7274bfec053f6da25c3e51abc90c0325814e11ff

[GitHub run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49722648685/job/153169680909) at 071469a32596ac6f143a5006e00f8e733942aec7 passed. Reproduce with the Inventory bot isolation lab workflow or [Linux instructions](../../../../Lab/README.md). The [test](../../../../Lab/parallel.py) assigns 32 synthetic companies numbered 3 through 34 one backend each, barcode 007 and 100 plus the company number in units. All 32 tried a neighbor's ticket and were denied. Each then ran its own lookup. The observer saw all 32 distinct backends waiting at the same transaction barrier before releasing any of them. 32/32 product IDs and quantities matched. No outstanding tickets remained. Earlier commit, rollback, revocation and PostgREST checks passed.

[Swift reader test](../../../../Tests/HostInventoryTests.swift) · from apps/InventoryBots with Swift 6.4.2 run

    CLANG_MODULE_CACHE_PATH=/private/tmp/cv-wave-modules swift test --disable-sandbox -j 2

The Mac denied nested SwiftPM sandbox creation. Retried this dependency-free package with the outer sandbox intact, corrected a Swift Testing diagnostic string compilation error, then 61/61 tests across 14 suites passed. Cache and CoreData notification diagnostics occurred. The intercepted response returned 14 units under unchanged identity. Five held replies were denied after changing company, store, user, logging out or returning to the original store with a rotated session generation. A host must rotate generation even if a user returns to the same store.

Synthetic only. No live database, model inference or hosted login. This measures overlapping transactions and a mocked reader, without measuring sustained throughput, UI rendering or cached transcripts. No deployment. Database teardown discards fixtures. Only tests and records changed. [Independent review pending](HANDOFF.md).
