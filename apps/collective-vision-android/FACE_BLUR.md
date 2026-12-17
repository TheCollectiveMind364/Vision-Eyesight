# Android on-device face blur

**December 16, 2026 · [Live Ask camera update](../InventoryBots/Academy/records/2026-12-16/android-counter/README.md)** · The table below records the December 14 baseline. Live Counter practice now opens the rear phone camera and displays the direct feed with permission. It does not automatically detect or blur faces. Keep people and private details out of view. The separate glasses and imported-photo paths retain their checks.

**Status:** Prototype in the app. Not measured on a phone. Not a claim that the recall or drop-rate floors are met.

**Date:** 2026-12-14

**Owner:** Not assigned. The ML Kit telemetry question below is open for the human owners.

## What this build does

One gate, `FramePrivacyGate`, sits in front of the two places this app holds camera pixels:

| Path | Pixels in this app? | Gated before use? |
|---|---|---|
| Glasses video, decoded in `MainActivity` and shown in the preview | Yes | Yes. Blurred copy, then the preview bitmap. The reused I420 scratch buffer is wiped after the copy. |
| Label photo chosen in Inventory, then on-device text recognition | Yes | Yes. The raw bitmap is recycled. OCR receives only a released frame. If the check fails, the photo is discarded and not read. |
| Phone camera preview or capture | No such source | Not applicable. This app does not open the phone camera. |
| Google Code Scanner barcode button | No. Play services returns a barcode value | Not blurred here. This app never sees that preview. |
| Object detector | No detector consumes frames. `PhysicalInstanceTracker` is not fed pixels | Not applicable |
| Feature print | No such path | Not applicable |
| Compressed glasses frames | Dropped before decode | Not shown. Not a blurred path. A future decoder must use the same gate. |

An empty face list means no faces only after any held boxes have expired. The last detected boxes stay in memory and are reused for five empty frames so one missed detection cannot show a face. They are cleared when the source changes, when the preview stops, or when the canary fails. They are not logged or saved. A throw, a 100 ms timeout, a cancelled task, a detector that is not ready, an invalid buffer, or a failed canary withholds the frame. A late detector result is discarded. Withheld glasses frames are not shown. A timeout or a cancelled check drops that frame and can leave the last released preview up. A failed canary clears the preview.

Detection uses the bundled model `com.google.mlkit:face-detection:16.1.7` (in the APK), fast mode, no landmarks, no classification, `minFaceSize` 0.05. Each box is padded by 30% on every side. James Berry approved keeping 30% on 2026-12-14. Blur block size is at least 16 pixels and otherwise about one eighth of the face width. Blur always returns a new array. The per-frame budget is 100 ms, also approved by James Berry on 2026-12-14.

DAT `VideoFrame` in mwdat-camera 1.1.1 has no rotation field, and the preview bitmap is those pixels with no extra rotation, so glasses frames pass rotation 0 to ML Kit. Label photos are decoded with `ImageDecoder`, which applies EXIF orientation before the pixels are read, so those also pass rotation 0. If a rotation other than 0 is passed, detector boxes are mapped from upright space back onto the source bitmap before blur.

The canary is the same synthetic drawing as fixture `standard-0` from `SyntheticFacePainter`, not a photograph. It runs at first use and again every five minutes while it is passing. While it is failing, the next frame tries again and nothing raw is shown.

On an API 36 Google APIs emulator (CI runs 49398809076 and 49400225805, 2026-12-14), bundled ML Kit in fast mode, one image at a time, 2 second budget, IoU 0.5: standard drawings 33/102 (32.4%), hard drawings 6/43 (14.0%), no detector errors. That is not the 99% / 95% floor, and it is not a result on real faces or on a moto g 2025. The earlier 320×400 canary drawing was not detected (0 boxes). The shipped canary is the `standard-0` drawing. Run 49400225805 reported `CANARY_RESULT detected=true boxes=1 overlapping=1` for that drawing.

## What is not claimed

- Recall on the standard or hard synthetic sets was not measured here. The release floor is 99% standard and 95% hard at IoU 0.5. The harness reports that arithmetic. A scripted detector can make the arithmetic true. That is not an ML Kit result.
- The fixtures are drawings. A score on them would not be a score on real faces. No scraped or real-person images are in the set. Source and licence are in `SyntheticFacePainter`: project-owned synthetic drawing, no third-party image, no real person's likeness.
- Drop rate and latency were not measured on a moto g 2025 64GB (XT2513V), or on any phone. The per-frame budget is 100 ms and the canary budget is 5 s. The 100 ms budget was set by the owner. It was not tuned by a device measurement. The target is every frame blurred and at most 10% dropped. This document does not say that target is met.
- Fast mode and a 0.05 minimum face size can miss faces. Faces narrower than about 5% of the image width are outside what this detector was asked to find. On-screen copy says detection can miss faces and that recall is not yet measured.
- Block size was not tested against a face-recognition model. Width/8 with a 16 pixel floor is the implemented rule, not a measured anonymity result.
- ML Kit may send usage metrics, not images, to Google. See [ML Kit Android data disclosure](https://developers.google.com/ml-kit/android-data-disclosure). This app does not upload frames. It does not add a `tools:node="remove"` block on datatransport. That choice is open.

## Retention

The gate does not write frames, crops, boxes, or face counts to disk, logs, or the network. It does keep the last face boxes in memory for up to five empty frames, then drops them. One preview bitmap is held until the next released frame or until the preview is cleared. That bitmap is filled only from a released frame. Label-photo bytes are wiped after the gate copies them, and the OCR bitmap is recycled when recognition finishes.

## Tests

Unit tests cover blur failure on bad input, edge clamping, copy semantics, block size, the fail-closed gate, canary scheduling, harness arithmetic, and the wording of the on-screen sentences. They do not run ML Kit.

`FaceRecallHarnessAndroidTest` is the on-device reporter. It does not assert the 99% / 95% floor. If the native library does not load, the test skips and recall stays unmeasured. A run on an emulator is not a moto g 2025 result.

## Open items

- Whether to block ML Kit usage metrics. Owner decision. Not done here.
- Measure recall of the synthetic sets on a device, and say plainly if the drawings are not detected.
- Measure dropped frames on a moto g 2025 64GB (XT2513V) at the glasses stream rate.
- DAT `VideoFrame` has no rotation field in mwdat-camera 1.1.1. A future SDK that adds rotation has to pass it into the gate. The mapping for 90, 180, and 270 is unit-tested. It has not been checked against a physical glasses frame.
- The barcode scanner preview remains outside this app.
- Live identification is still off. The gate does not feed an object detector or a feature print, because those callers do not exist.
