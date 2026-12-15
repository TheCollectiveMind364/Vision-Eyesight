import Foundation
import Vision

/// Text evidence extracted on-device. This is not a verified product identity.
struct RecognizedProductLabelLine: Equatable {
    let text: String
    /// Normalized rectangle (0...1), origin at the image's top-left.
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    /// Vision uses a normalized bottom-left origin; app results use top-left.
    init(text: String, visionBoundingBox box: CGRect) {
        self.text = text
        x = Double(box.minX)
        y = Double(1.0 - box.maxY)
        width = Double(box.width)
        height = Double(box.height)
    }
}

/// Uses Apple's on-device Vision text recognizer. The caller owns the image and
/// should discard it after recognition; this type never uploads or persists it.
struct ProductLabelTextRecognizer {
    /// `orientation` tells Vision which way is up in the pixel data (glasses frames
    /// may arrive rotated). Bounding boxes are relative to the upright image.
    /// The image must already be a FramePrivacyGate released frame.
    func recognize(_ frame: ReleasedFrame) throws -> [RecognizedProductLabelLine] {
        guard let cgImage = frame.cgImage else { return [] }
        return try recognize(cgImage: cgImage, orientation: .up)
    }

    fileprivate func recognize(cgImage: CGImage, orientation: CGImagePropertyOrientation = .up) throws -> [RecognizedProductLabelLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
        try handler.perform([request])

        return (request.results ?? []).compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            return RecognizedProductLabelLine(
                text: candidate.string,
                visionBoundingBox: observation.boundingBox
            )
        }
    }
}
