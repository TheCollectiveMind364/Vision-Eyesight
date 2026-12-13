# Face blur specification

**Status:** Proposed implementation contract. The gate is not implemented. This document does not claim that any device, detector, or test run has blurred a live frame.

**Date:** 2026-12-13

**Audited tree:** `main` at `0a4ffc033a1f9c95886c071dc3d045bcf8c74fe4`

**Purpose:** Tell the implementing team how on-device face blur must sit in front of every camera and still-photo path in Collective Vision, and which tests have to pass before that work is done.

**Related records:**

- `docs/inventory/PHYSICAL_OBJECT_OBSERVATION_CONTRACT.md` section 5 (line 75 at the audited commit) already requires local face detection and blur before preview, persistence, or downstream analysis, and says a helper or comment is not evidence.
- `docs/research/inventory/INVENTORY_BUILD_PLAN.md` item INV-04 still asks a human to decide photo retention and the employee notice. This spec does not decide INV-04.
- `docs/privacy/frame_sink_registry.txt` is the machine-readable list of raw frame sinks on the audited tree.
- `docs/privacy/fixtures/SYNTHETIC_FACE_V1_LICENSE.txt` is the license for the acceptance-test image.

## 1. Verified facts

These statements were checked on the audited tree by reading the files below. Draft pull requests were read through the GitHub API. Those branches were not checked out.

### 1.1 No live path blurs a frame

`I420FrameConverter.blurRegions` (`apps/collective-vision-android/app/src/main/java/com/collective/vision/camera/I420FrameConverter.kt`, function at line 64) pixelates rectangles locally. The comment at lines 17–19 tells callers to run it before display. A repository search at this commit finds the name only in that file. Nothing calls it. The observation contract says that helper and that comment are not evidence of protection.

The converter reuses `pixelScratch` across frames (lines 14–16 and 33–34). A preview that keeps that array shares storage with the next frame.

### 1.2 Android glasses preview publishes the decoded frame

`MainActivity.attachCameraAndStream` collects `addedCamera.stream.videoStream` (line 363), decodes with `frameConverter.toArgb` (line 365), builds a `Bitmap` (lines 374–376), stores it in `previewBuffer` (line 382), and publishes `previewImage = bitmap.asImageBitmap()` (line 383). `CollectiveVisionScreen` draws that image when it is non-null (lines 527–529). The stream is opened at 15 fps, low quality (`StreamConfiguration` at line 331).

`MetaDatMockDeviceIntegrationTest` reads `cameraStream.videoStream` and `I420FrameConverter().toArgb` (lines 93–105). It checks layout in memory. It does not blur.

`InventoryActivity.recognizeLabelPhoto` decodes a still photo with `ImageDecoder.decodeBitmap` (lines 417–431) and passes that bitmap to `ProductLabelTextRecognizer.recognize` (lines 440–441), which builds `InputImage.fromBitmap` (`ProductLabelTextRecognizer.kt` lines 47–48).

`InventoryActivity.startBarcodeScan` calls `GmsBarcodeScanning.getClient` (lines 464–478). The comment at lines 460–463 says Play services owns the camera and this app does not receive the frames. The live view is still a camera pointed at the room.

### 1.3 iOS glasses frames reach preview, OCR, and barcode detection unblurred

`MetaGlassesAdapter.startPreview` turns each camera frame into a `UIImage` with `frame.makeUIImage()` and calls `onFrame` (lines 147–149).

`MockGlassesAdapter` calls `onFrame` with its test pattern (line 46).

`VisionViewModel.attach` stores that image in `latestFrame` (lines 57–61).

`VisionScreen` draws `latestFrame` in the preview (lines 197–198) and in `FullScreenVideoView` (lines 369–370).

`CountScreen` draws `latestFrame` in the live header (lines 236–237).

`CollectiveVisionApp` passes `visionRef.latestFrame` into `RealInventoryDetector` (lines 29–30).

`RealInventoryDetector.nextDetection` reads `frameProvider()` (line 34), runs `VNDetectBarcodesRequest` (line 76), and runs `ProductLabelTextRecognizer.recognize` (line 46).

`BarcodeScannerView` presents `DataScannerViewController` (lines 8–17). That system camera UI does not hand the app a buffer.

`InventoryScreen.recognizeLabel` decodes a picked photo with `CGImageSourceCreateThumbnailAtIndex` (lines 650–661) and calls `ProductLabelTextRecognizer().recognize` (line 661).

### 1.4 Open draft pull requests add more raw preview paths

Both pull requests were open drafts on 2026-12-13. Neither diff adds `blurRegions` or `FramePrivacyGate`.

| Pull request | Head | What the diff does with frames |
|---|---|---|
| [#93](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/93) `ai/issue-85-efficientdet-lite0-integration` | `a2ff9730297745d4d74a15b1340b75e884538d54` | Adds `AndroidPhoneCameraSource.kt`. CameraX `ImageAnalysis` decodes a bitmap, runs `EfficientDetLiteObjectDetector.detect` on that bitmap, then invokes `onFrame`. Detector failure still delivers the bitmap. `MainActivity` stores that bitmap in `previewImage`. Adds `PhoneCameraAdapter.swift`, which builds a `UIImage` from the sample buffer and calls `onFrame`. The shared `VisionViewModel` callback still assigns `latestFrame`. |
| [#94](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/94) `ai/chatgpt/live-count`, based on the #93 branch | `8bfa3d7df9a1b7430930346bedfa0a112097bef4` | `PhoneCameraAdapter` orients the buffer and comments that this happens before preview, barcode recognition, and object inference. It still calls `onFrame` with the oriented image. `VisionViewModel` still assigns `latestFrame`. `RealInventoryDetector` reads that image for barcode, OCR, and `EfficientDetLiteObjectDetector.detect`. `FrontLabelReader.identify` accepts a `CGImage`. At this head the function discards the image and sends OCR text to the on-device Foundation model. `LiveShelfCounter` sees boxes, not pixels. `VisualReference` matches float vectors, not frames. |

Those files are absent from the audited tree. The registry's prospective markers (`ImageAnalysis`, `PhoneCameraAdapter`, `AndroidPhoneCameraSource`, `EfficientDet`, `detect(bitmap`, `detect(image:`, `FrontLabelReader`, `AVCaptureVideoDataOutput`, `toNv21Bitmap(`, `setAnalyzer(`, `detectAsync(`) fail the architecture test when one of those strings appears in a scanned file that does not call `FramePrivacyGate`.

## 2. Requirements

The identifiers are normative. An implementation is complete when every identifier below holds and the acceptance tests in section 10 pass un-skipped.

### FB-1 On-device face detection on both apps

Android and iOS each run a face-rectangle detector on the device.

- The detector returns rectangles in the pixel coordinate space of the frame it was given. Origin is top-left.
- The detector returns no crops, landmarks, embeddings, track ids, or names.
- Android packages the detector weights in the app. The frame path does not download a model. The comment in `I420FrameConverter.kt` names ML Kit face detection as an example of an on-device detector. Bundled ML Kit face detection meets this requirement when it does not fetch weights at runtime. An unbundled Play-services download on the frame path does not.
- iOS uses `VNDetectFaceRectanglesRequest` or another on-device Vision request that returns rectangles only. A network vision API does not meet this requirement.
- Tests inject `OnDeviceFaceDetector` so the pixel contract can run without a photographic face. Production builds construct the real detector. A debug flag that skips detection does not meet this requirement.

### FB-2 Every frame source is gated first

The gate runs on the raw frame before any of these see it:

- preview, including the full-screen preview
- object detector, including EfficientDet when pull requests #93 and #94 land
- OCR
- barcode decoding
- a buffer, cache, temp file, photo library, log, or other retention

Sources that must enter the gate:

- Meta glasses camera (Android DAT stream and iOS `MetaGlassesAdapter`)
- phone camera from pull request #93 (`AndroidPhoneCameraSource`, `PhoneCameraAdapter`), including later edits on pull request #94
- iOS `MockGlassesAdapter`
- still photos chosen for label OCR on either platform
- any later source that produces pixels from a camera or an image file

`I420FrameConverter.blurRegions` can be the pixelation routine inside the gate. Shipping that function, or leaving the comment, does not meet FB-2.

### FB-3 One choke point

Each app has one type that is allowed to publish a frame onward.

| App | File | Types |
|---|---|---|
| Android | `apps/collective-vision-android/app/src/main/java/com/collective/vision/privacy/FramePrivacyGate.kt` | `FramePrivacyGate`, `ReleasedFrame`, `LiveFramePipeline` |
| iOS | `apps/collective-vision-ios/CollectiveVision/Privacy/FramePrivacyGate.swift` | `FramePrivacyGate`, `ReleasedFrame`, `LiveFramePipeline` |

`ReleasedFrame`'s initializer is private to that file. No other file can construct one.

Raw camera types (`ImageProxy`, DAT `VideoFrame`, `CVPixelBuffer`, a `UIImage` or `Bitmap` just decoded from a camera or photo picker) stay inside the source adapter and the gate's input. Preview, EfficientDet, OCR, and barcode functions take `ReleasedFrame`.

`LiveFramePipeline.submit` is the only fan-out:

1. Call `FramePrivacyGate.accept`.
2. When the result is a released frame, pass that same object to preview, then the object detector, then OCR, then barcode. Inactive consumers get a no-op, not the raw frame.
3. When the result is withheld, pass `null` to preview and do not call the detector, OCR, or barcode.

Adapters may decode and rotate into a private buffer. They then call `submit` and drop their copy. They do not call `onFrame`, assign `latestFrame`, assign `previewImage`, or call a detector with the private buffer.

`VisionViewModel.latestFrame` stores a `ReleasedFrame` only. `onFrame` from an adapter is raw ingress into the pipeline, not a second publisher. Only `VisionViewModel.attach` assigns `onFrame`, and that closure calls `submit`.

### FB-4 Fail closed

When the detector is missing, throws, times out, or returns an error, the pipeline withholds the frame or replaces every pixel with black (`RGB(0, 0, 0)`). The raw frame is not shown, detected, read, or stored.

Prefer withhold: set the preview to the existing blank state and set the status text to `Preview withheld until on-device face blur succeeds.` Do not describe the camera as off while the stream is still running.

A thrown detector is caught inside `accept`. The exception does not escape to a `catch` that then displays the original bitmap.

### FB-5 No network for blur or detection

Detection and blur open no socket and issue no HTTP request. The privacy files must not reference `http://`, `https://`, `HttpURLConnection`, `OkHttp`, `URLSession`, or `ktor`.

OCR text that already came from a released frame may later be handled by existing on-device recognition. That later step is not a reason to send the raw frame anywhere.

This spec does not authorize upload of a blurred frame. INV-04 and the observation contract still govern any future upload.

### FB-6 No face retention

`accept` does not write a face crop, embedding, identity, landmark set, or the raw frame to disk, the photo library, logs, analytics, or Hive.

Face rectangles exist only for the duration of `accept`. They are not logged and not stored on the released frame.

The released frame owns its pixels. It does not alias `I420FrameConverter`'s scratch array, an `ImageProxy` plane, or a `CVPixelBuffer`. After `accept` returns, the raw buffer may be recycled or overwritten.

The preview keeps at most the latest released frame, recycles the previous one, and clears it on pause, stop, and withhold.

### FB-7 Blur the expanded face and leave the rest

For each rectangle the detector returns, expand every edge by `max(8, 25% of the box width, 25% of the box height)` pixels, then clip to the frame. Pixelate or otherwise destroy the pixels inside the expanded rectangle so the fixture contract in section 6 holds. Block pixelation with a block size of at least 16 pixels at the fixture resolution meets the contract. A solid fill of the expanded rectangle also meets it.

Pixels outside the expanded rectangles stay equal to the input, so product labels remain readable.

A frame whose detector returns no rectangle is released unchanged. That is the success path for a shelf with no face. It is not the path used when the detector failed. Failure uses FB-4.

### FB-8 Performance

These are budgets the implementation must meet on the pilot phones. This spec does not report a measurement.

- The Android glasses stream is requested at 15 fps (`MainActivity` line 331). Pull request #93's phone analyzer skips work inside a 200 ms window. The active source's rate is the rate the gate must keep up with.
- `accept` on a 640×480 frame finishes within 50 ms, covering detection and blur together.
- A frame that misses the budget, or arrives while `accept` is already running, is withheld. It is not published raw and it is not queued behind the in-flight frame. At most one `accept` runs at a time per pipeline.
- The gate allocates one output frame plus the detector's temporary input. It does not allocate a retained crop per face.

Run `accept` off the UI thread. Publish only the released result back to the UI.

### FB-9 Route every current consumer through the choke point

Section 5 lists them. The architecture test fails when a scanned file contains a registry marker and does not contain the token `FramePrivacyGate`, unless `frame_sink_registry.txt` still lists that exact path, marker, and count.

The ungated list may only shrink. Deleting a row is allowed in the same change that routes that sink through the gate. Adding a row is a new bypass and does not meet this spec.

System live scanners (`GmsBarcodeScanning.getClient`, `DataScannerViewController`) never yield a buffer the app can blur. Meeting FB-9 for those two call sites means removing the live system UI and decoding barcodes from a `ReleasedFrame` with an on-device barcode API (`VNDetectBarcodesRequest` is already used on the iOS glasses path).

`MetaDatMockDeviceIntegrationTest` may keep an in-memory check that the mock DAT buffer matches the I420 layout. It must not display, store, or hand those pixels to a detector. Once the gate exists, a bitmap built from that buffer goes through `accept` first.

### FB-10 Tests use the injected detector seam

Production constructs the real detector. Tests pass a fake that returns the chart's face rectangle, throws, or is null. The geometric chart is not a photographic face.

**Assumption:** a checkerboard rectangle will not be what ML Kit or Vision returns as a face. That was not measured here. Do not weaken FB-7 so that a missed detection on this chart counts as success. Add a photographic recall fixture only after a human approves a synthetic or otherwise licensed image. Do not use a photo of an employee, customer, or scraped person.

## 3. API the tests call

The production types live in the files in FB-3. The pending tests define the same shapes locally and throw until they are pointed at production. Names and behavior below are the contract.

Android, Kotlin:

```kotlin
data class RawFrame(
    val width: Int,
    val height: Int,
    val argb: IntArray,
    val source: FrameSource,
)

enum class FrameSource { META_GLASSES, PHONE_CAMERA, STILL_PHOTO, MOCK }

fun interface OnDeviceFaceDetector {
    fun detect(frame: RawFrame): List<android.graphics.Rect>
}

class ReleasedFrame private constructor(
    val width: Int,
    val height: Int,
    val argb: IntArray,
)

sealed class FrameRelease {
    class Shown(val frame: ReleasedFrame) : FrameRelease()
    data object Withheld : FrameRelease()
}

class FramePrivacyGate(private val detector: OnDeviceFaceDetector?) {
    fun accept(raw: RawFrame): FrameRelease
}

class LiveFramePipeline(private val gate: FramePrivacyGate) {
    fun submit(
        raw: RawFrame,
        preview: (ReleasedFrame?) -> Unit,
        detectObjects: (ReleasedFrame) -> Unit,
        readText: (ReleasedFrame) -> Unit,
        readBarcode: (ReleasedFrame) -> Unit,
    )
}
```

iOS, Swift:

```swift
struct RawFrame {
    var width: Int
    var height: Int
    var rgba: [UInt8] // 4 bytes per pixel, RGB in the first three, row-major, top-left origin
    var source: FrameSource
}

enum FrameSource { case metaGlasses, phoneCamera, stillPhoto, mock }

protocol OnDeviceFaceDetector {
    func detect(_ frame: RawFrame) throws -> [CGRect]
}

struct ReleasedFrame {
    fileprivate init(width: Int, height: Int, rgba: [UInt8])
    let width: Int
    let height: Int
    let rgba: [UInt8]
}

enum FrameRelease {
    case shown(ReleasedFrame)
    case withheld
}

struct FramePrivacyGate {
    init(detector: (any OnDeviceFaceDetector)?)
    func accept(_ raw: RawFrame) -> FrameRelease
}
```

`accept` copies `argb` / `rgba` before it blurs. A null detector returns `.withheld` or a fully black shown frame (FB-4). A detector that throws does the same. A detector that returns rectangles returns `.shown` with FB-7 applied.

`submit` follows the order in FB-3. Preview receives `nil` on withhold. Detector, OCR, and barcode are not called on withhold.

## 4. How a new consumer is prevented from bypassing the gate

A new preview, detector, or recognizer takes `ReleasedFrame` and is called from `LiveFramePipeline.submit` only.

A new camera source decodes into `RawFrame` and calls `submit`. It does not gain its own preview callback.

The registry test is the mechanical check. It scans the roots in `frame_sink_registry.txt` for the markers listed there.

**Limitation:** a file that contains the letters `FramePrivacyGate` is exempt for every marker in that file. The token is a tripwire for new files, not a proof about every branch inside a file that already calls the gate. Putting the token in a comment to silence the test does not meet this spec. Reviewers read the adapter. The pixel tests are the proof that the gate destroys the face.

## 5. Consumer list

Each row is a raw-frame sink on the audited tree. Each one routes through `LiveFramePipeline.submit` before the implementation is done. Line numbers are from `0a4ffc033a1f9c95886c071dc3d045bcf8c74fe4`.

| Path | What it does today | Lines |
|---|---|---|
| `apps/collective-vision-android/app/src/main/java/com/collective/vision/MainActivity.kt` | Glasses `videoStream` collect | 363 |
| same | `frameConverter.toArgb` | 365 |
| same | `previewBuffer = bitmap` | 382 |
| same | `previewImage = bitmap.asImageBitmap()` | 383 |
| same | Compose `bitmap = previewImage` | 529 |
| `apps/collective-vision-android/app/src/main/java/com/collective/vision/InventoryActivity.kt` | `ImageDecoder.decodeBitmap` for a label photo | 420 |
| same | `recognizer.recognize(bitmap)` | 441 |
| same | `GmsBarcodeScanning.getClient` live scanner | 478 |
| `apps/collective-vision-android/app/src/main/java/com/collective/vision/inventory/ProductLabelTextRecognizer.kt` | `InputImage.fromBitmap` | 48 |
| `apps/collective-vision-android/app/src/androidTest/java/com/collective/vision/MetaDatMockDeviceIntegrationTest.kt` | `cameraStream.videoStream` and `toArgb` | 93–105 |
| `apps/collective-vision-ios/CollectiveVision/Device/MetaGlassesAdapter.swift` | `frame.makeUIImage()` then `onFrame` | 147–149 |
| `apps/collective-vision-ios/CollectiveVision/Device/MockGlassesAdapter.swift` | `onFrame` test pattern | 46 |
| `apps/collective-vision-ios/CollectiveVision/Vision/VisionViewModel.swift` | `self.latestFrame = frame` | 60 |
| `apps/collective-vision-ios/CollectiveVision/Vision/VisionScreen.swift` | `Image(uiImage: frame)` preview and full screen | 198, 370 |
| `apps/collective-vision-ios/CollectiveVision/Count/CountScreen.swift` | `Image(uiImage: frame)` | 237 |
| `apps/collective-vision-ios/CollectiveVision/App/CollectiveVisionApp.swift` | `frameProvider: { visionRef.latestFrame }` | 30 |
| `apps/collective-vision-ios/CollectiveVision/Count/RealInventoryDetector.swift` | `frameProvider()`, barcode request, OCR | 34, 46, 76 |
| `apps/collective-vision-ios/CollectiveVision/Inventory/BarcodeScannerView.swift` | `DataScannerViewController` | 8 |
| `apps/collective-vision-ios/CollectiveVision/Inventory/InventoryScreen.swift` | thumbnail decode and OCR | 655, 661 |
| `apps/collective-vision-ios/CollectiveVision/Inventory/ProductLabelTextRecognizer.swift` | `func recognize(cgImage:)` | 28 |

Additional sinks that exist only on the draft pull request heads in section 1.4, and that must call `submit` before those pull requests merge:

| Path | Head | What it does |
|---|---|---|
| `apps/collective-vision-android/app/src/main/java/com/collective/vision/camera/AndroidPhoneCameraSource.kt` | #93 `a2ff973` | CameraX analysis, EfficientDet, then `onFrame` |
| `apps/collective-vision-android/app/src/main/java/com/collective/vision/vision/EfficientDetLiteObjectDetector.kt` | #93 | `detect` on a bitmap |
| `apps/collective-vision-android/app/src/main/java/com/collective/vision/MainActivity.kt` | #93 | phone-camera callback assigns `previewImage` from the raw bitmap |
| `apps/collective-vision-ios/CollectiveVision/Device/PhoneCameraAdapter.swift` | #93, edited on #94 `8bfa3d7` | sample buffer to `UIImage` to `onFrame` |
| `apps/collective-vision-ios/CollectiveVision/Count/EfficientDetLiteObjectDetector.swift` | #93, used by #94 | `detect(image:)` / `detectAsync` |
| `apps/collective-vision-ios/CollectiveVision/Count/RealInventoryDetector.swift` | #94 | barcode, OCR, and EfficientDet on the latest image |
| `apps/collective-vision-ios/CollectiveVision/Count/FrontLabelReader.swift` | #94 | accepts a `CGImage` |
| `apps/collective-vision-ios/CollectiveVision/Vision/VisionViewModel.swift` | #93 and #94 | still assigns `latestFrame` from `onFrame` |
| `apps/collective-vision-ios/CollectiveVision/Vision/VisionScreen.swift` and `Count/CountScreen.swift` | #93 and #94 | still draw `latestFrame` |

`LiveShelfCounter` and `VisualReference` on #94 do not read pixels at that head. Any later change that builds their inputs from a camera image uses a `ReleasedFrame`.

## 6. Fixture and pixel contract

Canonical files:

- `docs/privacy/fixtures/synthetic_face_v1.png`
- `docs/privacy/fixtures/synthetic_face_v1.txt`
- `docs/privacy/fixtures/generate_synthetic_face_v1.py`
- `docs/privacy/fixtures/SYNTHETIC_FACE_V1_LICENSE.txt`

The generator writes the PNG and the chart. Byte-identical copies live next to the Android unit tests, the Android instrumented assets, and the iOS test fixtures. The chart names those directories. The running unit test and the iOS test fail if a copy drifts.

**License:** CC0 1.0 Universal. The image is a procedural chart generated for this repository. It is not a photograph of a person. Do not replace it with a real person's face.

Chart `synthetic_face_v1`:

| Field | Value |
|---|---|
| Size | 96 × 96 |
| Face rectangle | x=32, y=32, width=32, height=32 |
| Bleed | 8 pixels. For this chart, `max(8, 25% of 32)` is 8, so the expanded box is x=24..72, y=24..72, exclusive of the far edge. |
| Background | RGB(0, 255, 0) |
| Face, `(x + y)` even | RGB(255, 0, 255), except the sentinel |
| Face, `(x + y)` odd | RGB(0, 255, 255) |
| Sentinel | (48, 48) = RGB(1, 2, 3) |
| Adjacent-channel limit inside the original face rectangle | 48 |
| Full-obscure color | RGB(0, 0, 0) |

PNG SHA-256 is recorded in the chart file and checked by the tests. At generation time it was `1693567747e114321e62653759d6ce4148aa695dfe1f94a45ccceb6fa6e7ffb2`.

Success path, detector returns the face rectangle and does not throw:

- Output size equals input size.
- Every pixel inside the expanded box differs from the input pixel.
- Every pixel outside the expanded box equals the input pixel.
- Inside the original face rectangle, each pixel and its right neighbor (when that neighbor is still inside the rectangle) have channel L1 distance at most 48. The same bound applies to the downward neighbor. L1 is `|r1-r2| + |g1-g2| + |b1-b2|`.
- Preview, object detector, OCR, and barcode are then called, in that order, with that output image only.

Fail-closed path, detector is null or throws:

- The result is withhold, or a same-size image whose every pixel is RGB(0, 0, 0).
- On withhold, preview receives null and the other three consumers are not called.
- On a black frame, all four consumers receive that black frame.
- No consumer receives RGB(1, 2, 3) at (48, 48).

## 7. Acceptance tests

| Test | Where | Runs today | What it asserts |
|---|---|---|---|
| `syntheticFaceChartMatchesItsPixelRulesAndCopies` | Android unit `FaceBlurAcceptanceTest` | yes | PNG matches the chart rules, the recorded SHA-256, and every copy |
| `auditedFrameSinksMatchTheRegistry` | Android unit | yes | Section 4 scan against `frame_sink_registry.txt` |
| `faceBlurGateIsNotImplementedYet` | Android unit and iOS | yes | `FramePrivacyGate.kt` and `FramePrivacyGate.swift` are absent. Delete this test in the change that adds them. |
| `syntheticFaceChartDecodesOnDevice` | Android instrumented `FaceBlurInstrumentedTest` | yes | The asset PNG decodes through `BitmapFactory` to the chart pixels |
| `syntheticFaceChartMatchesItsPixelRules` | iOS `FaceBlurAcceptanceTests` | yes | Same chart check, decoded inside the simulator test bundle |
| `auditedFrameSinksMatchTheRegistry` | iOS | yes | Same registry scan, using the source path compiled into the test |
| `faceRegionIsObscuredBeforePreviewDetectorOcrAndBarcode` | Android unit, Android instrumented, iOS | skipped | FB-7 and the fan-out order, injected face rectangle |
| `detectorErrorWithholdsOrFullyObscuresTheFrame` | all three | skipped | FB-4 for a throwing detector |
| `missingDetectorWithholdsOrFullyObscuresTheFrame` | all three | skipped | FB-4 for a null detector |
| `ungatedFrameSinkListIsEmpty` | Android unit and iOS | skipped | FB-9 end state: zero `ungated:` rows |
| `privacySourcesDoNotReferenceNetworkClients` | Android unit and iOS | skipped | FB-5 |

Android unit tests are `app/src/test/java/com/collective/vision/privacy/FaceBlurAcceptanceTest.kt`. Android instrumented tests are `app/src/androidTest/java/com/collective/vision/privacy/FaceBlurInstrumentedTest.kt` and run under `connectedDebugAndroidTest`, which is the existing emulator job. iOS tests are `apps/collective-vision-ios/CollectiveVisionTests/FaceBlurAcceptanceTests.swift`. That target is what `xcodebuild test` runs on an iPhone simulator. The project has no separate UI-test target, so the simulator bundle is the iOS instrumented run.

Skipped Android tests use `@Ignore`. Skipped iOS tests use Swift Testing `.disabled`. The skip message points here. `productionFaceBlurGate()` throws `PENDING` until the implementing change returns the real gate.

Enable the skipped tests in the same change that adds the gate:

1. Add the two production files from FB-3 and route every section 5 sink through `submit`.
2. Delete each `ungated:` row as that sink moves. Leave prospective markers in place.
3. Point `productionFaceBlurGate()` at the production type in the unit, instrumented, and iOS tests.
4. Remove `@Ignore` and `.disabled` from the tests in the table.
5. Delete `faceBlurGateIsNotImplementedYet`.

## 8. What this spec does not decide

- INV-04 photo retention period and the employee-notice wording. Those remain human decisions in `docs/research/inventory/INVENTORY_BUILD_PLAN.md`.
- Whether a blurred frame may ever be uploaded. This spec forbids network use for detection and blur. It does not approve a later upload.
- A model vendor for object detection. EfficientDet paths on the draft pull requests are consumers of released frames, not an approved SKU model.
- Ownership, consent text, or a change to the observation contract. Section 5 of that contract stays as written. This document says how to meet the blur sentence that is already there.

## 9. Preservation

This spec and its tests are additive. They do not replace `PHYSICAL_OBJECT_OBSERVATION_CONTRACT.md`, `I420FrameConverter.blurRegions`, or the draft pull requests. Rollback is reverting this branch. No migration runs, and no service is deployed.

## 10. Copy note (2026-12-13)

Sections 1–9 above are the contract copied from draft pull request #100 (`ai/privacy-guardian/face-blur-spec`). They were not rewritten. This branch implements that contract. The sentence in the header that says the gate is not implemented describes the audited tree, not this branch. No device has been claimed to pass the checklist.
