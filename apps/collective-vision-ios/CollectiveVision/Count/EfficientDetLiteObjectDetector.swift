import Foundation
import UIKit
import MediaPipeTasksVision

/// A COCO category plus its physical-object rectangle in normalized image coordinates.
/// This is deliberately not a product identity; SKU resolution remains barcode/OCR work.
struct GeneralObjectObservation {
    let category: String
    let confidence: Float
    let normalizedBounds: CGRect
    let frameTimestampMilliseconds: Int
}

enum EfficientDetLiteDetectorError: Error {
    case modelAssetMissing(String)
    case imageHasNoPixelBuffer
}

/// Small synchronized state box captured by MediaPipe's @Sendable callback.
private final class EfficientDetFrameResultState: @unchecked Sendable {
    private let lock = NSLock()
    private var frameSizes: [Int: CGSize] = [:]
    private let resultHandler: @Sendable (Int, [GeneralObjectObservation]) -> Void

    init(resultHandler: @escaping @Sendable (Int, [GeneralObjectObservation]) -> Void) {
        self.resultHandler = resultHandler
    }

    func remember(_ size: CGSize, for timestamp: Int) {
        lock.lock()
        frameSizes[timestamp] = size
        if frameSizes.count > 8 {
            for staleTimestamp in frameSizes.keys.sorted().prefix(frameSizes.count - 8) {
                frameSizes.removeValue(forKey: staleTimestamp)
            }
        }
        lock.unlock()
    }

    func takeSize(for timestamp: Int) -> CGSize? {
        lock.lock()
        defer { lock.unlock() }
        return frameSizes.removeValue(forKey: timestamp)
    }

    func removeSize(for timestamp: Int) {
        lock.lock()
        frameSizes.removeValue(forKey: timestamp)
        lock.unlock()
    }

    func deliver(_ timestamp: Int, _ observations: [GeneralObjectObservation]) {
        resultHandler(timestamp, observations)
    }
}

/// On-device MediaPipe EfficientDet-Lite0 live-stream adapter.
/// The bundled model is required; this adapter never downloads models or uploads frames.
final class EfficientDetLiteObjectDetector {
    private var detector: ObjectDetector?
    private let frameResultState: EfficientDetFrameResultState
    private let detectorLock = NSLock()

    init(
        modelName: String = "efficientdet_lite0_float16",
        minimumConfidence: Float = 0.5,
        resultHandler: @escaping @Sendable (Int, [GeneralObjectObservation]) -> Void
    ) throws {
        guard let modelPath = Bundle.main.path(forResource: modelName, ofType: "tflite") else {
            throw EfficientDetLiteDetectorError.modelAssetMissing(modelName + ".tflite")
        }
        self.frameResultState = EfficientDetFrameResultState(resultHandler: resultHandler)

        var options = ObjectDetectorOptions()
        options.baseOptions.modelAssetPath = modelPath
        options.runningMode = .liveStream
        options.scoreThreshold = minimumConfidence
        options.maxResults = 20
        let frameResultState = self.frameResultState
        options.liveStreamResultHandler = { result, timestampMilliseconds in
            guard case .success(let output) = result else {
                frameResultState.removeSize(for: timestampMilliseconds)
                frameResultState.deliver(timestampMilliseconds, [])
                return
            }
            guard let frameSize = frameResultState.takeSize(for: timestampMilliseconds) else { return }
            guard frameSize.width > 0, frameSize.height > 0 else { return }
            let observations = output.detections.compactMap { detection -> GeneralObjectObservation? in
                guard let category = detection.categories.max(by: { $0.score < $1.score }) else { return nil }
                let cgImageWidth = frameSize.width
                let cgImageHeight = frameSize.height
                let box = detection.boundingBox
                let left = max(0, min(CGFloat(cgImageWidth), box.minX))
                let top = max(0, min(CGFloat(cgImageHeight), box.minY))
                let right = max(left, min(CGFloat(cgImageWidth), box.maxX))
                let bottom = max(top, min(CGFloat(cgImageHeight), box.maxY))
                guard right > left, bottom > top else { return nil }
                return GeneralObjectObservation(
                    category: category.categoryName ?? "unknown",
                    confidence: category.score,
                    normalizedBounds: CGRect(
                        x: left / CGFloat(cgImageWidth),
                        y: top / CGFloat(cgImageHeight),
                        width: (right - left) / CGFloat(cgImageWidth),
                        height: (bottom - top) / CGFloat(cgImageHeight)
                    ),
                    frameTimestampMilliseconds: timestampMilliseconds
                )
            }
            frameResultState.deliver(timestampMilliseconds, observations)
        }
        detector = try ObjectDetector(options: options)
    }

    /// Live frames must be a ReleasedFrame from FramePrivacyGate.
    func detect(frame: ReleasedFrame, timestampMilliseconds: Int) throws {
        guard let image = frame.uiImage else { throw EfficientDetLiteDetectorError.imageHasNoPixelBuffer }
        try detect(image: image, timestampMilliseconds: timestampMilliseconds)
    }

    /// Feed decoded camera frames from a background queue with strictly increasing timestamps.
    fileprivate func detect(image: UIImage, timestampMilliseconds: Int) throws {
        guard let cgImage = image.cgImage else { throw EfficientDetLiteDetectorError.imageHasNoPixelBuffer }
        frameResultState.remember(CGSize(width: cgImage.width, height: cgImage.height), for: timestampMilliseconds)
        do {
            let mpImage = try MPImage(uiImage: image)
            detectorLock.lock()
            defer { detectorLock.unlock() }
            try detector?.detectAsync(image: mpImage, timestampInMilliseconds: timestampMilliseconds)
        } catch {
            frameResultState.removeSize(for: timestampMilliseconds)
            throw error
        }
    }

    func close() {
        detectorLock.lock()
        detector = nil
        detectorLock.unlock()
    }
}
