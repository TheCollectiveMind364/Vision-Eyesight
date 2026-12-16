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

    let scene: CameraScene

    private init(_ image: CGImage) throws {
        self.image = image
        guard let context = CGContext(data: nil, width: 12, height: 12, bitsPerComponent: 8,
                                      bytesPerRow: 12, space: CGColorSpaceCreateDeviceGray(),
                                      bitmapInfo: CGImageAlphaInfo.none.rawValue),
              let data = context.data else { throw Blocked.unavailable }
        context.interpolationQuality = .low
        context.draw(image, in: CGRect(x: 0, y: 0, width: 12, height: 12))
        scene = CameraScene(grid: Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self),
                                                           count: 144)), portrait: image.height > image.width)
    }

    private static func release(_ raw: CGImage, faceCount: Int?) throws -> Self {
        guard let faceCount else { throw Blocked.unavailable }
        guard faceCount == 0 else { throw Blocked.face }
        return try Self(raw)
    }

    #if CAMERA_FIXTURE_CHECKS
    static func permitsForTest(_ raw: CGImage, faceCount: Int?) -> Bool {
        (try? release(raw, faceCount: faceCount)) != nil
    }
    #endif

    /// No full-frame data, OCR text or codes leave this local question flow.
    func read(isActive: () -> Bool) throws -> ProductObservation {
        guard isActive() else { throw CancellationError() }
        // Isolate failures. Never rerun the privacy check on a different view.
        func run(_ request: VNRequest) throws {
            try VNImageRequestHandler(cgImage: image, orientation: .up).perform([request])
        }
        return try ProductObservation.inspect(isActive: isActive, codes: {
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
                return .init(result.string, result.confidence)
            }
        }, classify: {
            let types = VNClassifyImageRequest()
            try run(types)
            return types.results?.prefix(8).map { .init($0.identifier, $0.confidence) }
        })
    }
}
