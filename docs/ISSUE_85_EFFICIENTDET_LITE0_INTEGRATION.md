# Issue 85 — EfficientDet-Lite0 detector integration

Status: approved starting detector; integration work in progress.

## Selected baseline

- Runtime: Google AI Edge MediaPipe Tasks Vision.
- Model: EfficientDet-Lite0, float16 as the first on-device benchmark candidate.
- Input: 320 × 320 pixels.
- Labels: COCO's 80 common object categories.
- Inference: on-device only; camera frames must not be uploaded or persisted by this detector.
- Android package: `com.google.mediapipe:tasks-vision`.
- iOS Swift package: `https://github.com/google-ai-edge/mediapipe`, product `MediaPipeTasksVision`.

Google's Object Detector documentation lists EfficientDet-Lite0 as its recommended balance of latency and accuracy and provides int8, float16, and float32 variants. Both Android and iOS have documented live-stream APIs. Pin a reviewed SDK release rather than using a floating `latest.release` dependency.

## Model and licensing record

- Model source: Google-hosted MediaPipe EfficientDet-Lite0 float16 model, version 1:
  `https://storage.googleapis.com/mediapipe-models/object_detector/efficientdet_lite0/float16/1/efficientdet_lite0.tflite`
- MediaPipe source repository license: Apache-2.0.
- The published EfficientDet-Lite0 model distribution identifies the model as Apache-2.0. Preserve the applicable license and notices in the app's third-party notices.
- The model is trained on COCO. COCO annotations are CC BY 4.0; images in the dataset may have individual source licenses. This app distributes the pretrained model, not COCO training images.
- Before release, record the downloaded model's SHA-256, exact byte size, source URL, model version, and included notice files. Do not substitute an unverified mirror.

## Product identity and counting boundaries

EfficientDet-Lite0 identifies general categories such as bottle, cup, or person; it does not identify a store SKU or distinguish two visually identical products by SKU. Keep barcode/OCR/catalog matching as product-identity evidence. Never use OCR/barcode text rectangles as physical-object bounds.

The adapter must translate each detector result into the existing shared observation contract:
- canonical product key only when SKU/catalog evidence resolves identity;
- normalized physical-object bounding box in image coordinates (0..1);
- confidence in 0..1;
- monotonic frame timestamp / frame identity.

Unknown or ambiguous product identity must remain review-only and must not be silently assigned to a catalog SKU. Feed only real object boxes into the session-local physical-instance tracker. GPS is only a coarse area hint and must never suppress a same-SKU item by itself.

## Implementation progress (2026-12-12)

- Android pins `com.google.mediapipe:tasks-vision:1.2.3` and includes a VIDEO-mode EfficientDet adapter that emits category, normalized bounds, confidence, and the exact source-frame timestamp. The adapter is background-thread-only and fails closed if its model asset is missing.
- Android unit tests cover normalized bounds, out-of-frame rejection, confidence, and missing categories.
- iOS adds the `MediaPipeTasksVision` Swift package (minimum 1.3.0) and a live-stream adapter that pairs returned detections with source-frame dimensions/timestamps. Pending frame metadata is bounded because MediaPipe may drop busy frames.
- Android now has a CameraX phone-camera source using lifecycle-bound ImageAnalysis, runtime CAMERA permission, latest-frame backpressure, and background-thread bitmap conversion/inference. It is independent of Bluetooth, Meta registration, and glasses.
- Android phone-camera frames pass through the shared FramePrivacyGate before EfficientDet-Lite0 inference or preview display. Raw pixel arrays are cleared; the detector receives only the blurred output. General-object categories remain diagnostics only and are not SKU identities or inventory writes.
- The float16 model is fetched by CI through a checksum-pinned script; it is not committed as a binary. If the model asset is unavailable, the phone-camera preview can still run but detector initialization fails closed.
- Android's CameraX source is wired to the handset UI with runtime CAMERA permission, lifecycle-bound capture, and independent operation from Meta registration. It has not yet passed fresh Android CI or physical-device testing.
- iOS now selects either the iPhone AVFoundation source or the Meta glasses source through the shared adapter contract. VisionViewModel applies best-effort Vision face detection and blur before a frame reaches the preview or live-count detector; processing failures withhold the frame. This is not a guarantee of anonymization.
- The iOS camera path and privacy processing have not yet passed fresh iOS CI or physical-device acceptance.
- Platform dependency resolution and CI are running against the latest branch commit.

## Integration sequence

1. [Complete in source] Pin MediaPipe Tasks Vision on Android and add the iOS Swift package; confirm CI dependency resolution.
2. [In progress] Verify the model download checksum and packaging in Android/iOS CI builds.
3. [Implemented; verification pending] Android CameraX phone-camera capture, privacy-gate processing, and on-device inference; verify lifecycle, permission denial, stop/restart, and camera errors.
4. Connect verified barcode/OCR SKU evidence to the physical-instance tracker; never use a COCO category as a SKU.
5. Add deterministic tests for camera lifecycle, frame timestamps, confidence filtering, frame drops, multiple same-SKU objects, and unknown identity.
6. [Implemented; verification pending] Connect the iPhone AVFoundation source to the shared VisionViewModel, face-blur processing, and on-device detector/tracker.
7. [Implemented; hardware verification pending] Select Meta glasses as the alternate iOS camera source when supported hardware and permissions are available.
8. Benchmark and physically accept Android phone camera and iPhone camera first; test glasses when hardware is available.

## Safety gates

- No placeholder or mock frame may be reported as a live glasses stream.
- No detector result alone may update official inventory.
- Test counts remain session-local and never sync.
- Camera frames remain on-device and transient. Face blur is best-effort on both platforms and can miss faces.
- Location denial/unavailability falls back to camera-only behavior.
- Ambiguous reacquisition routes to manual review.
- Do not mark Issue 85 complete until physical-device acceptance passes on both platforms.

## Primary references

- Google AI Edge Object Detector: https://developers.google.com/edge/mediapipe/solutions/vision/object_detector
- Android setup: https://developers.google.com/edge/mediapipe/solutions/setup_android
- MediaPipe source and license: https://github.com/google-ai-edge/mediapipe
- EfficientDet-Lite0 model distribution: https://huggingface.co/litert-community/MediaPipe-ObjectDetector-EfficientDet-Lite0

### CI compile follow-up

- Android CameraX frames are converted from `YUV_420_888` to an NV21-backed bitmap without relying on an unavailable `ImageProxy.toBitmap()` extension.
- iOS MediaPipe category names are optional; missing names are represented as `unknown` for diagnostics only and never treated as SKU identity.
- Both fixes are committed; fresh Android and iOS CI runs are required before device testing or APK distribution.


### Latest iOS compile follow-up
The AVFoundation phone-camera adapter explicitly conforms to `AVCaptureVideoDataOutputSampleBufferDelegate`; a fresh iOS CI run is required to verify the Swift 6 build after this correction. No physical-device camera test has been performed.
