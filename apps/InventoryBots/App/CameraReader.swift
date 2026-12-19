import CoreGraphics
import Foundation
import Vision

/// One in-memory view for foreground product practice. No face detector or photo library.
struct ProductCameraFrame: Sendable {
    let image: CGImage
    let scene: CameraScene

    init?(_ image: CGImage) {
        guard image.width > 0, image.height > 0 else { return nil }
        self.image = image
        guard let context = CGContext(data: nil, width: 12, height: 12, bitsPerComponent: 8,
                                      bytesPerRow: 12, space: CGColorSpaceCreateDeviceGray(),
                                      bitmapInfo: CGImageAlphaInfo.none.rawValue),
              let data = context.data else { return nil }
        context.interpolationQuality = .low
        context.draw(image, in: CGRect(x: 0, y: 0, width: 12, height: 12))
        scene = CameraScene(grid: Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self),
                                                           count: 144)), portrait: image.height > image.width)
    }

    /// No full-frame data, OCR text or codes leave this local question flow.
    func read(question: ProductObservation.Question? = nil, isActive: () -> Bool) throws -> ProductObservation {
        guard isActive() else { throw CancellationError() }
        // Isolate reader failures while using the same view for every request.
        func run(_ request: VNRequest) throws {
            try VNImageRequestHandler(cgImage: image, orientation: .up).perform([request])
        }
        return try ProductObservation.inspect(question: question, isActive: isActive, codes: {
            let codes = VNDetectBarcodesRequest()
            codes.symbologies = [.ean8, .ean13, .itf14]
            try run(codes)
            return codes.results?.compactMap(\.payloadStringValue)
        }, text: {
            let text = VNRecognizeTextRequest()
            text.recognitionLevel = .accurate
            text.usesLanguageCorrection = false
            try run(text)
            return text.results?.sorted {
                $0.boundingBox.height > $1.boundingBox.height
            }.compactMap { line -> ProductObservation.Candidate? in
                guard let result = line.topCandidates(1).first else { return nil }
                return .init(result.string, result.confidence, top: 1 - Double(line.boundingBox.maxY))
            }
        }, classify: {
            let types = VNClassifyImageRequest()
            try run(types)
            return types.results?.prefix(8).map { .init($0.identifier, $0.confidence) }
        })
    }
}
