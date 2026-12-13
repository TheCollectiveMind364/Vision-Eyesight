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

/// On-device MediaPipe EfficientDet-Lite0 live-stream adapter.
/// The bundled model is required; this adapter never downloads models or uploads frames.
final class EfficientDetLiteObjectDetector {
    private var detector: ObjectDetector?
    private let resultHandler: ([GeneralObjectObservation]) -> Void
    private let frameSizeLock = NSLock()
    private var frameSizes: [Int: CGSize] = [:]

    init(
        modelName: String = "efficientdet_lite0_float16",
        minimumConfidence: Float = 0.5,
        resultHandler: @escaping ([GeneralObjectObservation]) -> Void
    ) throws {
        guard let modelPath = Bundle.main.path(forResource: modelName, ofType: "tflite") else {
            throw EfficientDetLiteDetectorError.modelAssetMissing(modelName + ".tflite")
        }
        self.resultHandler = resultHandler

        var options = ObjectDetectorOptions()
        options.baseOptions.modelAssetPath = modelPath
        options.runningMode = .liveStream
        options.scoreThreshold = minimumConfidence
        options.maxResults = 20
        options.liveStreamResultHandler = { [weak self] result, timestampMilliseconds in
            guard let self else { return }
            guard case .success(let output) = result else {
                self.resultHandler([])
                return
            }
            self.frameSizeLock.lock()
            let frameSize = self.frameSizes.removeValue(forKey: timestampMilliseconds)
            self.frameSizeLock.unlock()
            guard let frameSize, frameSize.width > 0, frameSize.height > 0 else { return }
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
            self.resultHandler(observations)
        }
        detector = try ObjectDetector(options: options)
    }

    /// Feed decoded camera frames from a background queue with strictly increasing timestamps.
    func detect(image: UIImage, timestampMilliseconds: Int) throws {
        guard let cgImage = image.cgImage else { throw EfficientDetLiteDetectorError.imageHasNoPixelBuffer }
        frameSizeLock.lock()
        frameSizes[timestampMilliseconds] = CGSize(width: cgImage.width, height: cgImage.height)
        // MediaPipe may drop frames while busy; cap pending dimensions to avoid stale growth.
        if frameSizes.count > 8 {
            for staleTimestamp in frameSizes.keys.sorted().prefix(frameSizes.count - 8) {
                frameSizes.removeValue(forKey: staleTimestamp)
            }
        }
        frameSizeLock.unlock()
        do {
            let mpImage = try MPImage(uiImage: image)
            try detector?.detectAsync(image: mpImage, timestampInMilliseconds: timestampMilliseconds)
        } catch {
            frameSizeLock.lock()
            frameSizes.removeValue(forKey: timestampMilliseconds)
            frameSizeLock.unlock()
            throw error
        }
    }

    func close() {
        detector = nil
    }
}
