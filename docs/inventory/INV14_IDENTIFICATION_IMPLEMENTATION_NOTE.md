# INV-14 identification — implementation note (2026-12-13)

This note records how the product-identification result is filled. It does not replace `docs/contracts/product-identification-result-v1.md` or draft PR #103.

## What calls what

Catalog matching goes through `TenantBoundCatalog`:

- `matchBarcode(rawValue:tenantId:context:)`
- `matchLabelLines(lines:tenantId:context:)`

Those signatures are the ones in section 8 of `docs/privacy/LOCAL_TENANT_BINDING_PLAN.md` on draft PR #103 (`ai/privacy-guardian/local-tenant-binding-plan`). That pull request is a plan and skipped stubs. It is not on main, so this branch adds the interface and a file reader. When #103 is implemented, these types should stay the same contract rather than forking a second one.

A nil `TenantContext`, or a `tenantId` that is not the context's tenant, returns `refused` and opens no directory. That becomes identification `status = unavailable` with no candidate ids. Manual search and manual count stay available.

An allowed read uses only `Shops/business-<lowercase-uuid>/collective-inventory.json` under Application Support (iOS) or `filesDir` (Android). It does not open `collective-inventory.json` at the device root, `Shops/practice/`, or another business directory. It does not write, and it does not union `SmithsWoodsCrossSeed`. The seed file is unchanged. Tests use their own barcode fixtures.

Barcode and SKU values are trimmed and compared without case. One hit returns that product id. Zero or several hits return no id and `refused = false`. A set product id is `method = barcode`, `status = matched`, `requiresHumanSelection = false`. OCR does not replace that id.

Label lines are ranked by score, highest first. The score stays below 1. Any OCR candidate list is `method = ocr`, `status = ambiguous`, `requiresHumanSelection = true`. An empty list is `unmatched`. OCR failure is `unavailable`. None of these results change a quantity.

## Live scanners and live frames

`liveFrameOcrAfterUnknownBarcode` is false. `RealInventoryDetector` still stops a live frame when the barcode is not in the list it was given, and this change does not edit that file. Draft PRs #94 and #104 already edit it. Still photos do continue from a missed barcode to label text.

The live iOS `DataScannerViewController` and the Android Play services barcode scanner stay in the app. This work does not remove them and does not add a switch that turns them on. Draft PR #104 is the face-blur change that gates live scanning. Still-photo identification is the path this work adds. `DisabledLiveFrameIdentification` refuses every call and does not build a `ReleasedFrame`.

## Not claimed

No physical-device run. No live database call. No inventory write from identification. Image bytes are not part of the result.
