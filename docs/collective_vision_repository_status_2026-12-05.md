# Collective Vision — Repository Integration Status

**Reviewed:** 2026-12-05  
**Status:** Working inventory of source branches and open pull requests; not a declaration that the platform is fully integrated or production-ready.

## Preservation note

The master index at `docs/PROJECT_INDEX.md` contains a historical maturity snapshot dated 2026-11-29. Its statements that application source and automated tests were not identified describe that earlier review. This dated status document supplements that snapshot; it does not replace or rewrite it. The original index and all source documents remain preserved.

## Current integration workstreams

| Workstream | Pull request | Current scope | Integration note |
|---|---:|---|---|
| Android glasses companion | [#13](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/13) | Native Android app and Meta DAT session/camera workflow | Main-based PR; physical glasses acceptance remains outstanding. |
| Android camera tests | Included in [#13](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/13) | Corrected I420 frame conversion tests | Former #14 branch was stale and has been closed as superseded; test commit is now on the current #13 head. |
| iOS prototype | Integrated into [#30](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/30) | Inventory, approvals, barcode, POS preview and vendor workflows moved into the canonical iOS app | PR #16 closed as superseded after the integrated app's iOS simulator workflow passed; prototype branch retained in history. |
| Android inventory | [#17](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/17) | Inventory operations, approval, audit, persistence, vendor and POS preview | Separate main-based workstream; reconcile domain behavior with both iOS projects. |
| Website | [#18](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/18) | Responsive The Collective / Collective Vision homepage, Hive visual identity, and Pages validation/deployment workflow | Ready for review; HTML/JavaScript validation passed. Browser review and Pages publication remain. |
| Hive protocol | Included in [#20](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/20) | v1 schemas and adapter contract | Former #19 is closed as superseded; #20 contains identical protocol files and tests plus the gateway simulator. |
| Hive simulator | [#20](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/20) | Local SQLite gateway simulator and authorization tests | Main-based; overlaps protocol files with #19 and must be reconciled. |
| Hive identity | [#21](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/21) | Ed25519 identity and signature verification | Stacked on #20. |
| Hive delivery | [#22](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/22) | Durable offline queue and retry lifecycle | Stacked on #21. |
| Hive Render shell | [#23](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/23) | Health endpoint and authenticated transport proposal | Stacked on #22; health-only deployment is not proof of live node connectivity. |
| Product unification map | [#27](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/27) | Product naming and integration plan | Documentation-only proposal; requires human review. |

## Important unresolved reconciliation items

1. **Existing iOS source:** `apps/collective-vision-ios/` is identified by the repository map, while #16 adds `apps/collective-vision-ios-chatgpt/`. Compare the existing iOS tree, provenance, features, and data formats before deciding how to share or converge code. Do not overwrite either project.
2. **Android overlap:** #13/#14 and #17 both touch `apps/collective-vision-android/`. Their branch ancestry and overlapping app files mean they must be integrated as a coordinated Android workstream, not treated as independent directory additions.
3. **Hive overlap:** #19/#20 both change protocol schemas, adapter docs, tests, and CI. #21–#23 form a dependent stack. Reconcile the shared files and preserve the full dependency chain before a combined CI run.
4. **Governance:** `docs/OPEN_QUESTIONS_AND_DECISIONS.md` still records unresolved authority and technical decisions. This status note does not resolve those questions or change governance.
5. **Data:** These pull requests describe code and synthetic/local test records. They do not establish that any external production database or device-held business data has been migrated. Any real-data migration requires source identification, backup, mapping, dry run, count/integrity checks, and a documented rollback.

## Safe next sequence

- Review and reconcile Android branch ancestry and shared files (#13, #14, #17).
- Compare both iOS source trees and inventory persistence formats (#16 and existing iOS source).
- Reconcile Hive protocol/simulator overlap (#19, #20), then validate the dependent identity → delivery → staging stack (#21–#23).
- Review the website independently (#18).
- Build a reviewed integration branch and run the combined workflows only after dependencies are coherent.
- Keep all pull requests open for human review; contributors must not merge their own PRs.



## Newly identified build issue and repair

- The historical CI run for #14 failed one test: `I420FrameConverterTest.usesPlanarChromaInUThenVOrder`. The converter's BT.601 limited-range calculation produced the expected blue-dominant pixel `0xff4562ff`; the test had asserted `0xff4676e2`, which did not match the implementation's coefficients.
- The assertion is corrected with an explanatory comment in #28. The repair was placed on a fresh branch based on the current #13 Android feature head because #14 had diverged from its base (3 commits ahead and 15 behind).
- The corrected test commit was fast-forwarded onto `feature/collective-vision-android-foundation`, the head branch for #13. The latest workflow on exact head `e384d2974a602fb0cbcfd41d043f3af8cbb5aadf` was in progress at the time of this update; verify its final result before treating the test repair as passing.
- Android PR #13 has a successful workflow on its current head. Android inventory PR #17 also has a successful workflow on its current head. These are separate checks; they do not validate a combined Android merge.

## Confirmed overlapping source files

- #13 and #17 both change 8 Android app/configuration files, including `MainActivity.kt`, the manifest, Gradle files, and app READMEs. They must be manually reconciled before one combined Android app branch is produced.
- #19 and #20 both change 6 Hive contract/workflow/schema/test files. The protocol foundation and simulator must be reconciled rather than merged blindly.
- #22 and #23 both change `tests/test_hive_delivery.py`; preserve the delivery tests from the dependent staging stack while reconciling.
- #16 and #17 currently have no identical changed paths, but shared inventory behavior and persistence formats still require a domain-level comparison.

## Consolidated integration pull requests

| Integration | Pull request | Included work | Current status |
|---|---:|---|---|
| Android unified app | [#29](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/29) | Meta DAT glasses app, corrected I420 tests, inventory domain/UI, barcode scanner, approvals, audit and local persistence | Open; latest code updated to instantiate the I420 converter correctly in unit tests; verify fresh CI before merge. |
| Existing iOS app | [#30](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/30) | Adds inventory and vendor workflows to the existing Claude-authored iOS app; retains original Vision screen and Xcode project | Open; iOS simulator build and tests passed on the exact PR head. |
| Hive platform | [#31](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/31) | Complete protocol → gateway → identity → reliable delivery → Render staging stack | Open; latest Hive contract/gateway CI passed and PR is mergeable. |

## Consolidation decisions made

- Android camera-test PR #14 was closed as superseded after its test changes were moved onto the current Android feature branch. A follow-up CI run exposed that the tests called an instance method statically; the tests now instantiate `I420FrameConverter` on both the standalone Android branch and unified Android integration branch.
- Hive PR #19 was closed as superseded because its protocol documents, schemas, and schema tests were identical to those in #20; #20's workflow additionally tests the gateway.
- Hive stack PRs #20–#23 were closed as superseded after a main-targeted umbrella PR #31 was created from the full dependent stack. The source branch history remains included in #31.
- The existing iOS app at `apps/collective-vision-ios/` is the canonical iOS app. Inventory files from the separate prototype are being incorporated into that app's filesystem-synchronized source group; the duplicate prototype is not being made the new canonical app.

## Current verification snapshot

- Hive umbrella PR #31: successful workflow on hardened head `145d0ca892e941ff3b536133d5aafd47944845fe`, including schema, gateway, authenticated transport, synthetic two-node, delivery, and health tests. Synthetic tests only.
- Android PR #29: the I420 test was corrected to instantiate `I420FrameConverter` before calling `toArgb`. The integrated Android checks found and corrected two issues: a stale `this@MainActivity` label after renaming the screen to `InventoryActivity`, and a missing Kotlin test runtime dependency for the copied inventory test suite. The latest head `28aaebcfab23559eff9212768c6b83ea16ccddab` includes both fixes plus the dark/amber palette alignment; fresh CI run `47587226799` is in progress.
- iOS PR #30: the first integrated simulator run passed on head `ab333098afd28a71d3c110d08ef2654475c9a8e5`. Inventory was then changed to start empty rather than seed demo stock, and the README was updated; a fresh simulator workflow is running on head `c6d51b2e43048a30dc8be5ec1fc191d2b04a6694`; simulator parallel testing is disabled to avoid flaky duplicate-clone failures.
- The existing iOS app at `apps/collective-vision-ios/` remains canonical. Inventory files from the separate prototype are incorporated into its filesystem-synchronized source group; PR #16 is closed as superseded and its branch remains in history.

## Contributor branch reconciliation

The reviewed Claude/Grok branches are behind the current `main` branch and contain no unique commits ahead of `main` at the time of comparison:
- `ai/claude/ios-collective-vision`: 0 ahead / 21 behind.
- `ai/claude/food-operator-alignment`: 0 ahead / 18 behind.
- `ai/grok/food-operator-vision`: 0 ahead / 9 behind.

The current iOS app already present on `main` is therefore the canonical source to preserve and extend. No separate newer Claude iOS commit was found that needs to be cherry-picked.

## Cross-PR file overlap check

The five main-targeted integration/review PRs (#18, #27, #29, #30, #31) currently have no identical changed file paths between any pair. They can be reviewed and merged independently without direct file-level conflicts; normal post-merge CI should still be run after the combined changes land.

## Suggested human merge sequence

1. #27 — establish the Collective Vision product identity and integration/data-migration documentation.
2. #29 — merge the unified Android glasses + inventory app after its current-head CI passes.
3. #30 — merge the existing iOS app with inventory and delivery after its current-head simulator CI passes.
4. #31 — merge the complete Hive service stack after its current-head synthetic CI passes.
5. #18 — merge the website and Pages workflow after review of the responsive page; deploy only through the approved main-branch workflow.

The five PRs currently have no changed-file path overlap. Re-run the repository's combined workflows after all merges. Do not treat successful CI as physical device, live POS, production database, or real-node acceptance.
