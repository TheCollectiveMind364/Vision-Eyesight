# Addendum — live count on the face-blur branch

**Date:** 2026-12-13  
**Does not replace** [IOS_INVENTORY_HANDOFF.md](IOS_INVENTORY_HANDOFF.md). That handoff still describes draft PR #94 at `8bfa3d7` on `ai/chatgpt/live-count`.

This addendum records the copy of those commits onto `ai/inventory-flow/face-blur`.

## Frame path

Preview, EfficientDet, barcode reads inside the count detector, OCR, `FrontLabelReader`, `ProductAppearance`, and `CountScreen` take a `ReleasedFrame` from `FramePrivacyGate` / `LiveFramePipeline`. `ReleasedFrame` is still constructible only in the gate file. A missing or withheld frame produces no detection and no preview. No photo or face box is stored by these paths. No network call was added on the frame path.

## Portrait-only rear camera

`CollectiveVision-Info.plist` still lists `UIInterfaceOrientationPortrait` only, from PR #93. The phone adapter still uses the rear camera. `AVCaptureDevice.RotationCoordinator` sets the connection angle and withholds the preview when that angle is missing. The Vision screen's Rotate 90° control adds one extra quarter-turn on top of that angle. Landscape is not implemented. This is not a device-test result. iOS checks on a folding iPhone are for Robbie. Android checks are for James or another Android tester.

## Live barcode scanners

This copy does not remove or turn on the live system barcode scanners. Their default-off privacy-gate flag stays with PR #104.
