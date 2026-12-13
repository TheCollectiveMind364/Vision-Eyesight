import Foundation
import Vision
import UIKit

/// The source image never leaves this analysis call. Only label text, general
/// appearance hints and the numeric Vision descriptor are returned.
struct ProductAppearance: Sendable {
    let title: String
    let unit: String
    let notes: String
    let fingerprint: Data?

    let options: [String]
    let guidance: String
    var draft: ScanDraft { ScanDraft(title: title, unit: unit, notes: notes, fingerprint: fingerprint,
                                     options: options, guidance: guidance) }

    static func read(_ source: UIImage, isBox: Bool, framed: Bool = false) async throws -> ProductAppearance {
        try await read(source, isBox: isBox, framed: framed, registrationRegion: nil)
    }

    private static func read(_ source: UIImage, isBox: Bool, framed: Bool,
                             registrationRegion: NormalizedBoundingBox?) async throws -> ProductAppearance {
        let detections = (isBox || framed) ? [] : (try? await ShelfInference().objects(in: source)) ?? []
        return try await Task.detached(priority: .userInitiated) {
            guard let original = source.cgImage else { throw CocoaError(.fileReadCorruptFile) }
            // Use the same object crop at enrollment and comparison. When the
            // detector misses, a tightly framed front label is still useful.
            let candidates = isBox ? rectangles(original) : detections.map(\.bounds)
            let centered = candidates.filter {
                $0.isValid && abs($0.centerX - 0.5) < 0.25 && abs($0.centerY - 0.5) < 0.3
            }.max { $0.width * $0.height < $1.width * $1.height }
            let region = framed ? registrationRegion : centered
            let analysisCrop = region.flatMap { $0.isValid ? crop(original, $0) : nil }
            let image = analysisCrop ?? source
            guard let cg = image.cgImage else { throw CocoaError(.fileReadCorruptFile) }
            let orientation = CGImagePropertyOrientation(image.imageOrientation)
            let handler = VNImageRequestHandler(cgImage: cg, orientation: orientation)
            let classes = VNClassifyImageRequest()
            try? handler.perform([classes])
            let tags = (classes.results ?? []).filter { $0.confidence >= 0.45 }
                .prefix(4).map { $0.identifier.replacingOccurrences(of: "_", with: " ") }
            let lines = (try? ProductLabelTextRecognizer().recognize(cgImage: cg, orientation: orientation)) ?? []
            let prominent = lines.sorted { $0.height > $1.height }.map(\.text)
            // A barcode pass provides identity evidence, never a name from the back panel.
            let (title, guidance) = framed ? ("", "") : await FrontLabelReader.identify(image: cg, lines: prominent)
            let options = Array(LabelIdentity.candidates(prominent).prefix(10))
            let unit = isBox ? "box" : (["bottle", "can", "jar", "bag", "box"].first { word in
                tags.contains { $0.lowercased().split(separator: " ").contains(Substring(word)) }
            } ?? (cg.height > cg.width * 2 && !detections.isEmpty ? "bottle" : "item"))
            var parts: [String] = []
            if !title.isEmpty { parts.append("The most prominent text reads “\(title)”.") }
            if let colors = colorSummary(cg) { parts.append(colors) }
            if !tags.isEmpty { parts.append("Possible visual features include " + tags.joined(separator: ", ") + ".") }
            // The full-frame fallback is for label review only, never enrollment.
            let fingerprint = enrollmentCrop(analysisCrop, in: original, region: region).flatMap { descriptor($0) }
            return ProductAppearance(title: title, unit: unit, notes: parts.joined(separator: " "), fingerprint: fingerprint, options: options, guidance: guidance)
        }.value
    }

    // Sample the center of the package, avoiding the outer background.
    private static func colorSummary(_ cg: CGImage) -> String? {
        guard let ctx = CGContext(data: nil, width: 32, height: 48, bitsPerComponent: 8,
                                  bytesPerRow: 128, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let ptr = ctx.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 32, height: 48))
        func dominant(_ rows: Range<Int>) -> String {
            var counts: [String: Int] = [:]
            for y in rows {
                for x in 8..<24 {
                    let i = (y * 32 + x) * 4
                    let r = Double(ptr[i]), g = Double(ptr[i+1]), b = Double(ptr[i+2])
                    let peak = max(r,g,b), delta = peak - min(r,g,b)
                    var color = peak < 50 ? "black" : peak > 202 ? "white" : "gray"
                    if peak >= 50 && delta > peak * 0.22 {
                        let hue = peak == r ? (g-b)/delta : peak == g ? 2+(b-r)/delta : 4+(r-g)/delta
                        let degrees = (Int(hue * 60) + 360) % 360
                        switch degrees {
                        case 18..<45: color = peak < 155 ? "brown" : "orange"
                        case 45..<70: color = "yellow"
                        case 70..<165: color = "green"
                        case 165..<195: color = "teal"
                        case 195..<255: color = "blue"
                        case 255..<310: color = "purple"
                        case 310..<342: color = "pink"
                        default: color = "red"
                        }
                    }
                    counts[color, default: 0] += 1
                }
            }
            return counts.max { $0.value < $1.value }?.key ?? "neutral"
        }
        return "The center appears mostly \(dominant(15..<33)), with \(dominant(4..<14)) near the top and \(dominant(34..<44)) near the bottom."
    }

    static func draft(for source: UIImage, region: NormalizedBoundingBox?) async throws -> ScanDraft {
        try await read(source, isBox: false, framed: true, registrationRegion: region).draft
    }

    // Cap both the claimed region and the actual crop after pixel rounding.
    // Cropping alone does not establish that the frame was screened for faces.
    static func enrollmentCrop(_ image: UIImage?, in frame: CGImage, region: NormalizedBoundingBox?) -> UIImage? {
        guard let region, region.isValid, region.width * region.height <= 0.5,
              let image, let pixels = image.cgImage,
              Double(pixels.width) * Double(pixels.height) <= Double(frame.width) * Double(frame.height) * 0.5
        else { return nil }
        return image
    }

    private static func descriptor(_ image: UIImage) -> Data? {
        guard let cg = image.cgImage else { return nil }
        let request = VNGenerateImageFeaturePrintRequest()
        request.revision = VNGenerateImageFeaturePrintRequestRevision2
        let handler = VNImageRequestHandler(cgImage: cg, orientation: CGImagePropertyOrientation(image.imageOrientation))
        guard (try? handler.perform([request])) != nil, let print = request.results?.first,
              print.elementType == .float, print.elementCount > 0,
              print.data.count == print.elementCount * MemoryLayout<Float>.stride else { return nil }
        return print.data
    }

    private static func rectangles(_ cg: CGImage) -> [NormalizedBoundingBox] {
        let request = VNDetectRectanglesRequest()
        request.maximumObservations = 8
        request.minimumConfidence = 0.8
        request.minimumSize = 0.16
        request.minimumAspectRatio = 0.2
        try? VNImageRequestHandler(cgImage: cg).perform([request])
        return (request.results ?? []).map {
            let r = $0.boundingBox
            return .init(x: r.minX, y: 1 - r.maxY, width: r.width, height: r.height)
        }
    }

    private static func crop(_ cg: CGImage, _ box: NormalizedBoundingBox) -> UIImage? {
        let width = Double(cg.width), height = Double(cg.height)
        let rect = CGRect(x: box.x * width, y: box.y * height,
                          width: box.width * width, height: box.height * height)
        guard let cropped = cg.cropping(to: rect.integral) else { return nil }
        return UIImage(cgImage: cropped)
    }

    static func suggest(_ image: UIImage, objects: [LiveShelfCounter.Object],
                        labels: [LiveShelfCounter.Label], catalog: [VisualReference]) async -> [String: Int] {
        await Task.detached(priority: .userInitiated) {
            guard let cg = image.cgImage else { return [:] }
            let packages = catalog.filter(\.isBox)
            let bottles = catalog.filter { !$0.isBox }
            var regions = objects.filter { $0.confidence >= 0.5 }.map { ($0.bounds, false) }
            if !packages.isEmpty { regions += rectangles(cg).map { ($0, true) } }
            var used: [NormalizedBoundingBox] = []
            var totals: [String: Int] = [:]
            for (box, isBox) in regions.prefix(10) where box.isValid {
                let candidates = isBox ? packages : bottles
                guard !candidates.isEmpty,
                      !labels.contains(where: { $0.bounds.intersectionOverUnion(with: box) > 0 }),
                      !used.contains(where: { $0.intersectionOverUnion(with: box) > 0.25 }),
                      let photo = crop(cg, box), let probe = descriptor(photo),
                      let name = VisualReference.match(probe, among: candidates) else { continue }
                used.append(box)
                totals[name, default: 0] += 1
            }
            return totals
        }.value
    }
}
