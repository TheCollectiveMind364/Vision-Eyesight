# Product identification result contract — v1

Status: implementation contract for INV-14. This contract is additive and does not authorize inventory writes, photo upload, or cross-tenant catalog access.

## Result

A product-identification attempt returns:

- `method`: `barcode`, `ocr`, `manual`, or `unmatched`.
- `rawBarcodeValue` and `barcodeSymbology`: nullable; present only when a barcode was decoded.
- `recognizedLines`: ordered OCR text lines. Each line contains text and a normalized bounding box (`x`, `y`, `width`, `height`) in the range 0...1, with origin at the image's top-left.
- `candidateProductIds`: zero or more product IDs from the currently selected business catalog, ordered by match score descending.
- `requiresHumanSelection`: true for OCR and ambiguous matches; false only when a barcode maps uniquely to a product in the selected catalog.
- `status`: `matched`, `ambiguous`, `unmatched`, or `unavailable`.

## Ordering and boundaries

1. Decode barcode first. A unique barcode match takes precedence over OCR.
2. If barcode is absent or not found, perform on-device OCR and use its text only as search evidence.
3. Candidate lookup must be scoped to the active business/tenant. No global product lookup.
4. OCR never establishes a verified identity; present candidates for human selection.
5. This contract identifies products only. It does not estimate quantity or mutate product/catalog/stock records.
6. Keep the image on device. Do not upload or persist it for this task.
7. If camera permission, OCR, barcode decoding, or catalog access is unavailable, manual search/count remains available.

Platform implementations may expose native SDK types internally, but values crossing the app/domain boundary must follow this normalized contract.

## Implementation note — 2026-12-13

Code that follows this contract, and the tenant-scoped lookup it calls, is in:

- `apps/collective-vision-ios/CollectiveVision/Inventory/ProductIdentification.swift`
- `apps/collective-vision-ios/CollectiveVision/Inventory/TenantBoundCatalog.swift`
- `apps/collective-vision-android/app/src/main/java/com/collective/vision/inventory/ProductIdentification.kt`
- `apps/collective-vision-android/app/src/main/java/com/collective/vision/inventory/TenantBoundCatalog.kt`

The lookup signatures match draft PR #103 section 8. That plan is not on main. A refused lookup is `status = unavailable` with no candidate ids. Only a unique barcode or SKU hit is `status = matched`. OCR candidates stay `ambiguous` until a person picks one. Details are in `docs/inventory/INV14_IDENTIFICATION_IMPLEMENTATION_NOTE.md`. This paragraph does not change the rules above.
