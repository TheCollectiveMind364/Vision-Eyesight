# Physical Object Observation Contract

**Status:** implementation contract for Issue #85. This document defines the boundary between camera inference, product identification, and session-local instance tracking. It does not select or authorize a model vendor, upload camera frames, or write inventory.

## 1. Purpose and pipeline boundary

The camera pipeline must produce two independent kinds of evidence and join them only when the association is defensible:

1. **Physical-object evidence** — a detector identifies the visible extent of each countable physical unit in a frame.
2. **Product-identity evidence** — barcode, QR, OCR, catalog lookup, or an explicitly approved classifier proposes a catalog SKU/product key.

A barcode/OCR label rectangle is never a physical-object bounding box. A product identity match does not prove how many physical units are present. Generic object detection does not prove SKU identity.

The pipeline is:

`camera frame → local privacy processing → physical-object detections + SKU evidence → association → confidence/review gate → session-local tracker`

No step in this contract creates an official inventory movement. A named human confirmation remains required by the inventory approval architecture.

## 2. Canonical observation

Each platform adapter must map native detector output to the same logical record:

| Field | Type | Required | Meaning |
|---|---|---:|---|
| `observationId` | opaque string | yes | Unique within the count session; not a SKU or stable cross-session identity. |
| `sessionId` | opaque string | yes | Active count session identifier. |
| `frameId` | opaque string or monotonic integer | yes | Identifies the source frame; all observations from one frame share it. |
| `capturedAt` | UTC timestamp | yes | Capture time, not inference-completion time. |
| `imageWidth`, `imageHeight` | positive integers | yes | Dimensions of the image coordinate space before display cropping. |
| `bounds` | normalized rectangle | yes | Physical-object box in the source image coordinate space. |
| `objectClass` | string | yes | Detector class (for example, package/container); not a product SKU. |
| `objectConfidence` | number 0..1 | yes | Confidence that this physical object/box exists. |
| `productKey` | catalog key or null | no | Candidate SKU associated with the object; null means unidentified. |
| `identityMethod` | enum | yes | `barcode`, `qr`, `ocr_catalog_match`, `approved_classifier`, or `unknown`. |
| `identityConfidence` | number 0..1 or null | yes | Confidence in SKU identity, separate from object confidence. |
| `evidenceRefs` | opaque local references | yes | References to evidence regions/results; never raw credentials or personal data. |
| `modelId`, `modelVersion` | strings or null | yes | Exact pinned detector/model identity; null for non-model evidence. |

Normalized rectangle coordinates are relative to the full source frame, with origin at the top-left:

- `x`, `y`, `width`, `height` each lie in 0..1.
- Width and height must be greater than zero.
- `x + width` and `y + height` must not exceed 1 (allow only a documented floating-point tolerance).
- Rotation, mirroring, and crop transforms must be applied before normalization; the coordinate space must not silently change between frames.

## 3. Association rules

- Associate SKU evidence to a physical-object box only when the evidence region overlaps or is otherwise geometrically linked to that object under a tested rule.
- If one barcode/OCR region could refer to multiple physical objects, do not copy the identity to all boxes. Mark the association ambiguous and request review.
- If a physical box has no reliable SKU association, retain it as an unidentified object for review; do not invent a product key.
- If SKU identity is reliable but physical-object detection is absent, the evidence may support product lookup but must not be passed to the physical-instance tracker as a countable object.
- Keep object confidence and identity confidence independent. A high SKU confidence cannot compensate for a missing/low-confidence object box.

## 4. Tracker integration

The iOS and Android session-local trackers receive only observations with:
- a valid physical-object box,
- a non-null product key from an allowed identity source,
- object and identity confidence meeting the configured acceptance thresholds, and
- a frame ID newer than the last processed frame in that session.

The tracker owns instance identity across frames. A SKU key is not an instance ID.

Required behavior:
- Repeated frames of one object emit one count event.
- Two distinct same-SKU objects in one frame can emit two separate count events.
- A reacquired object that cannot be safely distinguished from a new object emits a manual-review event.
- Location is only a coarse area hint. It must never suppress a distinct same-SKU object in the same area.
- A new count session resets tracker state. No cross-session identity is inferred from camera imagery or location.

## 5. Privacy and processing

- Frame acquisition starts only after explicit user action and applicable permission.
- Face detection/blur must execute locally before preview display, persistence, or any downstream analysis that could expose an unblurred frame. A helper function or code comment is not evidence that the active frame path is protected.
- Stop must stop frame acquisition and downstream processing, not merely hide the preview.
- No frame or inference result is transmitted to a cloud model unless a separate, explicit, reviewed authorization and data path exists.
- Do not persist raw coordinates, face data, or frame imagery beyond the approved local session policy.
- Do not add telemetry containing images, OCR text, barcodes, product labels, or personal data.

## 6. Test-count isolation

Any temporary scan-as-+1 test behavior is a test-only session mode with an explicit expiry/removal step. It must:
- remain in local session state,
- never call inventory movement, receiving, adjustment, sync, or Hive write paths,
- be disabled outside the explicitly authorized test window, and
- have tests proving that no official inventory state changes.

Normal production quantity estimation must remain separate and must not be replaced by the temporary +1 rule.

## 7. Required contract tests

Both platforms must test equivalent fixtures for:

1. Valid normalized boxes at image edges and center.
2. Invalid negative, zero-size, out-of-bounds, NaN, and infinite geometry rejection.
3. Distinct same-SKU boxes in one frame remain distinct.
4. Label rectangle alone never creates a physical-object observation.
5. One label ambiguous across multiple boxes produces review, not duplicate SKU assignment.
6. Repeated frames for one object produce one tracker count.
7. Occlusion and uncertain reacquisition produce review.
8. Location unavailable/denied does not disable camera-only counting.
9. Stop and session reset clear pending observations and tracker state.
10. Test-only +1 behavior cannot mutate official inventory or sync.

## 8. Model selection gate (human decision)

Before a production detector is integrated, record:
- model source and exact immutable version/hash,
- license and commercial-use terms,
- supported object classes and known limitations,
- model file size, runtime/delegate requirements, and memory use,
- on-device latency and thermal/battery measurements on the supported iPhone and Android target,
- representative evaluation results for the actual stock categories and packaging,
- face/privacy processing order, and
- upgrade/rollback policy.

A generic pretrained detector may provide object boxes but does not identify the shop's SKU catalogue. A SKU-specific model requires a representative, licensed training/evaluation set. Do not claim SKU recognition until measured against that set.

## 9. Current implementation boundary

- PR #83 supplies session-local physical-instance trackers and tracker tests.
- PR #86 supplies the Android Meta DAT camera-stream implementation in a draft PR; its physical Ray-Ban validation remains outstanding.
- The iOS live DAT camera path has been exercised on Robbie's iPhone, but the count screen still needs a real detector wired to actual frames.
- The Android tracker must be fed from the real DAT frame path only after the camera-stream PR is integrated and the frame format/rotation are validated on hardware.
- This contract is not a claim that either app currently performs production object detection.

## 10. Initial on-device detector research (December 12, 2026)

The following are implementation candidates, not an approved model choice:

### Google ML Kit object detection and tracking

Google documents native Android and iOS APIs for on-device object detection and stream tracking. The built-in detector can return up to five objects per frame, object bounding boxes, and tracking IDs in stream mode. It can optionally assign broad categories (such as food), but those categories are not shop SKU identities. Google also documents custom LiteRT image-classification models for classifying detected regions; this is distinct from supplying a custom object-detection model.

Implications:
- It is a useful low-friction baseline for proving the cross-platform frame-to-box adapter and tracking behavior.
- The five-object limit and the documented optimization for one prominent live object make it a questionable sole detector for dense shelves/freezers where many same-SKU units may appear together.
- Built-in broad labels cannot be treated as catalog SKU evidence.
- Bundled custom classification models can work offline, but still do not replace a detector capable of producing all required physical-object boxes.

Official documentation:
- Android custom-model object detection: https://developers.google.com/ml-kit/vision/object-detection/custom-models/android
- iOS custom-model object detection: https://developers.google.com/ml-kit/vision/object-detection/custom-models/ios
- ML Kit object detection overview: https://developers.google.com/ml-kit/vision/object-detection

### Separate custom detector runtime

Google's LiteRT/TensorFlow Lite object-detection codelab demonstrates an EfficientDet-Lite model trained on COCO and deployed on Android. It detects general COCO categories, not the Collective's product SKUs. A custom trained detector would require a representative labeled dataset for the actual product/package classes and an explicit license review for both the model weights and training data.

Official implementation reference: https://developers.google.com/codelabs/tflite-object-detection-android

### Recommendation for the next engineering spike

Build a detector adapter behind the observation contract and benchmark:
1. ML Kit built-in object detection as a baseline for the iOS and Android frame streams.
2. A separately trained/bundled detector candidate if the baseline misses dense or small packages, subject to license and packaging review.

Use the same recorded, consented test frames on both phones. Measure per-frame recall for distinct physical units, duplicate boxes, false positives, box stability across motion/occlusion, latency, memory, and thermal behavior. Include dense same-SKU stacks and partially occluded packages. Do not enable official counting based on a generic COCO label or the ML Kit five-object result ceiling.

**No model vendor or model weights are approved by this research note.**
