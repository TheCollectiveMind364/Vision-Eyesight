# Preserved live barcode scanners

**Status:** preserved, not compiled. Robbie approved this on 2026-12-13.

These files are the previous live barcode scanners. They are not part of either app target. A default build does not compile or call them.

## Why they were removed from the apps

`GmsBarcodeScanning` on Android and `DataScannerViewController` on iOS open a system camera. Collective Vision never receives those frames, so `FramePrivacyGate` cannot blur faces before the preview. The face-blur contract requires blur before display. The scanners could not meet that rule.

The default barcode flow is a still photo. That photo is submitted to `FramePrivacyGate` before on-device barcode reading.

## How a live scanner could come back

Restore one of these files into the app target only together with a design that yields each camera frame to the app before it is shown. That frame has to go through `FramePrivacyGate.accept` / `LiveFramePipeline.submit`, and only the `ReleasedFrame` may be displayed or decoded. Putting the old call back behind a flag does not meet the contract, because the system UI would still show the raw camera.

| File | Previous call |
|---|---|
| `AndroidPlayServicesBarcodeScanner.kt` | `GmsBarcodeScanning.getClient` in `InventoryActivity` |
| `IosDataScannerBarcodeView.swift` | `DataScannerViewController` in `BarcodeScannerView` |

The Android file also depended on `com.google.android.gms:play-services-code-scanner`, which is no longer an app dependency.
