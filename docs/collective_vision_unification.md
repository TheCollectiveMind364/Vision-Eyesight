# Collective Vision — Unified Integration Plan

**Product identity:** Collective Vision  
**Repository:** TheCollectiveMind364/Vision-Eyesight  
**Plan status:** Integration plan; this document does not claim that all application branches, data stores, or deployments have already been merged.

## Goal

Bring all existing Collective application work into one coordinated product named **Collective Vision**. The platform has shared identity and services while retaining modular Android, iOS, web, and backend components. "One system" does not mean flattening every source file into one file.

## Integration map

| Area | Existing source | Unified role |
|---|---|---|
| Android and Meta wearables | `apps/collective-vision-android/` and Android feature branches | Android client and glasses companion |
| Existing iOS application | `apps/collective-vision-ios/` | iOS client; retain source and history |
| Additional iOS prototype | Historical branch `ai/chatgpt/ios-native-port` (`apps/collective-vision-ios-chatgpt/`) | Source reference for inventory, approvals, barcode, POS preview, and vendor workflows |
| Inventory | Android/iOS inventory modules and shared contracts | Common inventory behavior and audit semantics |
| Hive network | `hive_gateway/`, `schemas/hive/`, Hive tests and docs | Authenticated node messaging and delivery |
| Website | `website/` | Collective Vision web experience |
| Shared capabilities | `collective/` | Shared AI bridge and platform protocols |

## Consolidation rules

1. Use Collective Vision as the product name in new user-facing surfaces and documentation.
2. Preserve existing application directories, commit history, and provenance during migration.
3. Reconcile duplicate implementations by comparing behavior, tests, and platform requirements; do not choose a winner based only on branch age.
4. Keep platform-specific code in platform projects. Share contracts, service APIs, and domain behavior where appropriate.
5. Preserve node authentication, signed envelopes, authorization scopes, tenant boundaries, idempotency, expiry, and audit trails.
6. Preserve inventory confirmation, significant-change management approval, stale-count checks, and append-only movement history.
7. Migrate real application data only through explicit export/import steps with validation, backups, record counts, and rollback. Never substitute synthetic test data for production data.
8. Keep credentials out of Git and provision runtime secrets through the hosting platform's secret store.

## Integration sequence

1. **Identity and map:** establish Collective Vision naming and document all source projects.
2. **Branch reconciliation:** inspect open pull requests and contributor branches; identify dependencies and conflicts; integrate in dependency order.
3. **Domain convergence:** align inventory models, approval semantics, and audit contracts across Android and iOS.
4. **Hive adapters:** connect each client through authenticated, least-privilege node adapters; retain offline behavior and idempotent delivery.
5. **Website and service wiring:** align branding, links, environment configuration, and staging health checks.
6. **Data migration:** inventory each source database/file store, take backups, validate schemas and ownership, run a dry-run import, reconcile counts, then perform an approved migration.
7. **System verification:** run all platform CI suites, Hive protocol/security tests, integration tests, migration checks, and device acceptance tests before production promotion.

## Current verified boundaries

- Hive protocol and staging work has automated synthetic tests. A passing simulated two-node exchange is not proof that two real devices or production nodes are connected.
- Android and iOS workflows have separate build/test responsibilities. Physical glasses, barcode scanning, and device persistence still require hardware acceptance where indicated by their project checklists.
- The existing iOS application is canonical. Inventory and vendor source from the separate prototype has been integrated into `apps/collective-vision-ios/`; the prototype PR is closed as superseded, and its branch remains in Git history for provenance. Do not add a second iOS app target.
- A green CI run does not validate a production data migration or live external integration.

## Completion criteria

- All intended source branches are represented in reviewed integration commits or explicitly recorded as deferred.
- Android, iOS, website, and backend builds pass their relevant checks.
- Shared inventory contracts and manager approval behavior are consistent.
- Authenticated node-to-node integration is tested using provisioned staging identities.
- Data migration has validated backups, record counts, integrity checks, and rollback evidence.
- Device-specific acceptance is recorded separately from simulator tests.
- Release documentation identifies what is live, what remains a prototype, and any operational limitations.


## Repository status addendum

The dated branch and pull-request inventory is maintained in [Collective Vision repository integration status](collective_vision_repository_status_2026-12-05.md). It supplements the historical `docs/PROJECT_INDEX.md` snapshot without replacing it, records the open PR dependency stacks, and identifies the Android, iOS, and Hive overlap that must be reconciled before a combined integration build.


## Data migration

The detailed export/import safeguards are maintained in [Collective Vision data migration](collective_vision_data_migration.md). No production inventory export has been imported yet, and the mobile stores remain device-local until an approved shared destination is implemented.
