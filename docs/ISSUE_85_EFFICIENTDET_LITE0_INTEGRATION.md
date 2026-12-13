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
- The model binary is not yet bundled, and neither adapter is connected to the production Meta frame collector or SKU-resolution/tracker pipeline. No live object detection is enabled or claimed.
- Platform dependency resolution and CI are running against the latest branch commit.

## Integration sequence

1. [In progress] Add and pin MediaPipe Tasks Vision on Android and iOS; verify dependency resolution and platform deployment compatibility.
2. Bundle the same verified float16 model asset on both platforms, with license notices and checksum.
3. Implement platform adapters using the SDK live-stream APIs. Bound in-flight work and reject stale/out-of-order results.
4. Convert model boxes into normalized image coordinates and map category/SKU evidence without confusing category with SKU.
5. Feed observations to the existing physical-instance trackers.
6. Add deterministic adapter tests for coordinates, confidence filtering, timestamps, frame drops, multiple same-SKU objects, and unknown identity.
7. Benchmark float16 and int8 on Robbie's iPhone and the Android secondary phone; select release precision from measured latency, memory, thermal behavior, and detection quality.
8. Physical-device acceptance with Meta camera streams on both phones.

## Safety gates

- No placeholder or mock frame may be reported as a live glasses stream.
- No detector result alone may update official inventory.
- Test counts remain session-local and never sync.
- Camera frames remain on-device and transient.
- Location denial/unavailability falls back to camera-only behavior.
- Ambiguous reacquisition routes to manual review.
- Do not mark Issue 85 complete until physical-device acceptance passes on both platforms.

## Primary references

- Google AI Edge Object Detector: https://developers.google.com/edge/mediapipe/solutions/vision/object_detector
- Android setup: https://developers.google.com/edge/mediapipe/solutions/setup_android
- MediaPipe source and license: https://github.com/google-ai-edge/mediapipe
- EfficientDet-Lite0 model distribution: https://huggingface.co/litert-community/MediaPipe-ObjectDetector-EfficientDet-Lite0
