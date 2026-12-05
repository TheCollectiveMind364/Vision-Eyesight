# Collective Vision — Repository Integration Status

**Reviewed:** 2026-12-05  
**Status:** Working inventory of source branches and open pull requests; not a declaration that the platform is fully integrated or production-ready.

## Preservation note

The master index at `docs/PROJECT_INDEX.md` contains a historical maturity snapshot dated 2026-11-29. Its statements that application source and automated tests were not identified describe that earlier review. This dated status document supplements that snapshot; it does not replace or rewrite it. The original index and all source documents remain preserved.

## Current integration workstreams

| Workstream | Pull request | Current scope | Integration note |
|---|---:|---|---|
| Android glasses companion | [#13](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/13) | Native Android app and Meta DAT session/camera workflow | Main-based PR; physical glasses acceptance remains outstanding. |
| Android camera tests | [#14](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/14) | I420 frame conversion tests | Stacked on the Android feature branch used by #13; review together. |
| iOS prototype | [#16](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/16) | Separate SwiftUI inventory and Vision prototype | Keep its source/history intact while comparing with the existing iOS project. |
| Android inventory | [#17](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/17) | Inventory operations, approval, audit, persistence, vendor and POS preview | Separate main-based workstream; reconcile domain behavior with both iOS projects. |
| Website | [#18](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/18) | Static responsive website and Pages workflow | Main-based; browser and Pages deployment checks remain. |
| Hive protocol | [#19](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/19) | v1 schemas and adapter contract | Main-based protocol foundation. |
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
5. **Data:** These pull requests describe code and synthetic/local test records. They do not establish that external production databases or Robbie's separately held data have been migrated. Any real-data migration requires source identification, backup, mapping, dry run, count/integrity checks, and a documented rollback.

## Safe next sequence

- Review and reconcile Android branch ancestry and shared files (#13, #14, #17).
- Compare both iOS source trees and inventory persistence formats (#16 and existing iOS source).
- Reconcile Hive protocol/simulator overlap (#19, #20), then validate the dependent identity → delivery → staging stack (#21–#23).
- Review the website independently (#18).
- Build a reviewed integration branch and run the combined workflows only after dependencies are coherent.
- Keep all pull requests open for human review; contributors must not merge their own PRs.
