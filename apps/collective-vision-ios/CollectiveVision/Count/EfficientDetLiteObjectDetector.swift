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
            let observations = output.detections.compactMap { detection -> GeneralObjectObservation? in
                guard let category = detection.categories.max(by: { $0.score < $1.score }),
                      let cgImageWidth = output.image.width as Int?,
                      let cgImageHeight = output.image.height as Int?,
                      cgImageWidth > 0, cgImageHeight > 0 else { return nil }
                let box = detection.boundingBox
                let left = max(0, min(CGFloat(cgImageWidth), box.minX))
                let top = max(0, min(CGFloat(cgImageHeight), box.minY))
                let right = max(left, min(CGFloat(cgImageWidth), box.maxX))
                let bottom = max(top, min(CGFloat(cgImageHeight), box.maxY))
                guard right > left, bottom > top else { return nil }
                return GeneralObjectObservation(
                    category: category.categoryName,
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
        let mpImage = try MPImage(uiImage: image)
        try detector?.detectAsync(image: mpImage, timestampInMilliseconds: timestampMilliseconds)
    }

    func close() {
        detector = nil
    }
}
