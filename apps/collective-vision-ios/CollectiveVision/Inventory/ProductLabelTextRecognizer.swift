import Foundation
import Vision
import ImageIO

/// Text evidence extracted on-device. This is not a verified product identity.
struct RecognizedProductLabelLine: Equatable {
    let text: String
    /// Normalized rectangle (0...1), origin at the image's top-left.
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

enum ProductLabelRecognitionError: Error {
    case noImage
}

/// Uses Apple's on-device Vision text recognizer. The caller owns the image and
/// should discard it after recognition; this type never uploads or persists it.
struct ProductLabelTextRecognizer {
    func recognize(cgImage: CGImage) throws -> [RecognizedProductLabelLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        return (request.results ?? []).compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox
            return RecognizedProductLabelLine(
                text: candidate.string,
                x: Double(box.minX),
                y: Double(1.0 - box.maxY),
                width: Double(box.width),
                height: Double(box.height)
            )
        }
    }
}
