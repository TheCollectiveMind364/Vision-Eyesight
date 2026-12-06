# Collective Vision iOS — Inventory integration

The existing Claude-authored `apps/collective-vision-ios/` project remains the canonical iOS application and retains its original Vision screen, session reducer, adapter boundary, project settings, and test suite.

The additional inventory implementation from the iOS prototype has been integrated into that existing Xcode project under `CollectiveVision/Inventory/`. The Xcode project uses filesystem-synchronized groups, so the new Swift files are automatically included without replacing the project file or changing the app's bundle identifier.

## Current app tabs

- **Vision:** original glasses connection/session experience. The current adapter remains a simulator; this integration does not claim live Meta iOS connectivity.
- **Count:** local inventory, barcode scanning, stock adjustments, management approvals, movement history, and review controls.
- **Purchases:** existing placeholder; receipt/purchase ledger is not yet implemented.
- **Deliveries:** local vendor delivery planner.
- **Review:** existing placeholder; cross-source reconciliation is not yet implemented.

## Data and security boundaries

- Inventory is stored locally in the app's Application Support directory.
- A new installation starts with an empty inventory; no demo products are seeded into operational records.
- Existing local JSON inventory format compatibility is retained.
- Manager PIN verification uses the iOS Keychain with this-device-only accessibility.
- Significant changes can require manager approval using both absolute and percentage thresholds.
- Approval decisions and stock movements are retained in history; reversals append a compensating movement.
- Square models support preview/planning only. No OAuth token, merchant secret, live catalog sync, or live stock mutation is implemented.
- No real production database or external data has been imported by this change.

## Verification

The `collective-vision-ios.yml` workflow builds and runs the full existing iOS test suite plus the integrated inventory tests on an iPhone simulator. Simulator CI does not prove physical-device camera behavior, Meta glasses connectivity, or live POS connectivity.
