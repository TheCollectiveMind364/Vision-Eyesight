# Collective Vision Android

Android client for Collective Vision. Inventory workflows, Meta wearables integration, and live camera preview.

## Live inventory matching (Kroger test)

`RealInventoryDetector` (in `inventory/`) provides on-device OCR + barcode matching against the local inventory catalog, matching the iOS real detector path.

- Frames are processed and discarded immediately.
- No upload.
- Matches surface without manager approval for the test.
- Grocery-friendly.

Full wiring into the live camera preview in `InventoryActivity` can be completed after the morning test if needed. The detector class is ready.

See the main repository README and FOUNDATION.md for the overall platform.
