import CoreGraphics
import Foundation
import Vision

/// Only this gate can release pixels to the viewfinder or product reader.
/// Withhold the entire frame if a face is detected or detection fails.
struct CheckedProductFrame: Sendable {
    let image: CGImage

    enum Blocked: Error { case face, unavailable }

    static func check(_ raw: CGImage) throws -> Self {
        let face = VNDetectFaceRectanglesRequest()
        do { try VNImageRequestHandler(cgImage: raw, orientation: .up).perform([face]) }
        catch { throw Blocked.unavailable }
        return try release(raw, faceCount: face.results?.count)
    }

    private init(_ image: CGImage) { self.image = image }

    private static func release(_ raw: CGImage, faceCount: Int?) throws -> Self {
        guard let faceCount else { throw Blocked.unavailable }
        guard faceCount == 0 else { throw Blocked.face }
        return Self(raw)
    }

    #if CAMERA_FIXTURE_CHECKS
    static func permitsForTest(_ raw: CGImage, faceCount: Int?) -> Bool {
        (try? release(raw, faceCount: faceCount)) != nil
    }
    #endif

    /// No full-frame data, OCR text or codes leave this local question flow.
    func read(isActive: () -> Bool) throws -> ProductObservation {
        guard isActive() else { throw CancellationError() }
        let codes = VNDetectBarcodesRequest()
        codes.symbologies = [.ean8, .ean13, .itf14]
        let text = VNRecognizeTextRequest()
        text.recognitionLevel = .accurate
        text.usesLanguageCorrection = false
        let reader = VNImageRequestHandler(cgImage: image, orientation: .up)
        try reader.perform([codes, text])
        guard isActive() else { throw CancellationError() }
        let labels = (text.results ?? []).sorted {
            $0.boundingBox.height > $1.boundingBox.height
        }.compactMap { line -> ProductObservation.Candidate? in
            guard let result = line.topCandidates(1).first else { return nil }
            return .init(result.string, result.confidence)
        }
        let types = VNClassifyImageRequest()
        // Classification is optional. A generic class never verifies a SKU.
        try? reader.perform([types])
        guard isActive() else { throw CancellationError() }
        return ProductObservation(lines: labels,
            barcodes: (codes.results ?? []).compactMap(\.payloadStringValue),
            categories: (types.results ?? []).prefix(8).map { .init($0.identifier, $0.confidence) })
    }
}
