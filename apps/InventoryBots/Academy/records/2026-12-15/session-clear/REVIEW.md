# Session-only chat · December 15, 2026 MST

Codex · ai/codex/academy-natural-language · [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · base 071469a · [source fingerprints and UTC excerpts](results.txt) · [prior delayed response checks](../wave/REVIEW.md)

The practice UI now scopes visible turns and model context to one session. Company chat opens without reading prior exchanges. New interactive replies stay in memory. Leaving, losing foreground focus or ending the session clears conversation state and drafts. End session broadcasts across practice windows. Late tool and model completions must match the current generation. The shop demo simulates sign-out. Existing archives, explicit reports, audit metadata, routine records and approved stock remain on disk. This is session clearing, not secure erasure or production authentication.

From apps/InventoryBots on Apple silicon, Swift 6.4.2, local fixtures only, two build jobs. SwiftPM uses the outer workspace sandbox.
```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/cv-wave-modules swift test --disable-sandbox -j 2
swiftc -module-cache-path /private/tmp/cv-wave-modules -swift-version 6 -Xfrontend -disable-sandbox -j 2 -o /private/tmp/cv-session-bots -parse-as-library App/*.swift App/Core/*.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift
```

63/63 Swift tests passed in 14 suites. The Mac app compiled and linked. The sandbox logged CoreData notification and cache diagnostics. North → South → North started empty each time with correct balances of 14, 7 and 14. Previously saved fixture history remained intact. Stale AI, guide and tool replies could not enter the new transcript. The earlier five delayed reader denials and unchanged-session control passed. No hosted data, live AI, phone or UI automation. Revert only the session change after review if needed, keeping customer use blocked because the previous UI loaded local archives.
73105aabd2c990b87b8db57582adae518bfbe096320eecdca04864ef045343e1  apps/InventoryBots/Academy/records/2026-12-15/session-clear/results.txt
