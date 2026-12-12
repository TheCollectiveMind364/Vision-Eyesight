// Real item detector for live count.
// Samples the current glasses camera frame, runs on-device OCR + barcode detection,
// and matches against the local inventory catalog. Frames are discarded immediately.
// Nothing is uploaded or stored. Preliminary visual estimate only.

import Foundation
import UIKit
import Vision

@MainActor
final class RealInventoryDetector: ItemDetector {
    private let frameProvider: () -> UIImage?
    private let productsProvider: () -> [InventoryProduct]
    private let textRecognizer = ProductLabelTextRecognizer()

    /// Lowered for the Kroger test so common grocery labels surface more easily.
    private let matchThreshold: Double = 0.45

    init(frameProvider: @escaping () -> UIImage?, productsProvider: @escaping () -> [InventoryProduct]) {
        self.frameProvider = frameProvider
        self.productsProvider = productsProvider
    }

    func reset(for location: StorageLocation) {}

    func nextDetection(in location: StorageLocation) async throws -> Detection? {
        try await Task.sleep(for: .milliseconds(700))

        guard let image = frameProvider(),
              let cgImage = image.cgImage else { return nil }

        let products = productsProvider()
        guard !products.isEmpty else { return nil }

        // Prefer barcode matches (highest confidence).
        if let barcodeMatch = try? detectBarcodeMatch(cgImage: cgImage, products: products) {
            return barcodeMatch
        }

        // Fall back to OCR label text.
        let lines: [RecognizedProductLabelLine]
        do { lines = try textRecognizer.recognize(cgImage: cgImage) } catch { return nil }
        guard !lines.isEmpty else { return nil }

        var best: (product: InventoryProduct, confidence: Double)?

        for line in lines {
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard text.count >= 3 else { continue }

            for product in products {
                let score = matchScore(text: text, product: product)
                if score > (best?.confidence ?? 0) {
                    best = (product, score)
                }
            }
        }

        guard let match = best, match.confidence >= matchThreshold else { return nil }

        // Label recognition identifies the product for human review.
        // It does not count units. Quantity remains unknown (nil) until a separate
        // visual counting step exists. Do not treat identification as a verified count of 1.
        return Detection(
            key: match.product.id.uuidString,
            name: match.product.name,
            category: match.product.location,
            lowCount: nil,
            highCount: nil,
            confidence: match.confidence,
            evidence: .labelRecognized
        )
    }

    private func detectBarcodeMatch(cgImage: CGImage, products: [InventoryProduct]) throws -> Detection? {
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.ean13, .ean8, .upce, .code128, .qr]

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        guard let results = request.results else { return nil }

        for observation in results {
            guard let payload = observation.payloadStringValue, !payload.isEmpty else { continue }
            let code = payload.trimmingCharacters(in: .whitespacesAndNewlines)

            if let product = products.first(where: { $0.barcode == code || $0.sku == code }) {
                // Barcode match identifies the product for human review.
                // It does not count units. Quantity remains unknown.
                return Detection(
                    key: product.id.uuidString,
                    name: product.name,
                    category: product.location,
                    lowCount: nil,
                    highCount: nil,
                    confidence: 0.98,
                    evidence: .labelRecognized
                )
            }
        }
        return nil
    }

    private func matchScore(text: String, product: InventoryProduct) -> Double {
        let needle = text.lowercased()
        let name = product.name.lowercased()
        let sku = product.sku.lowercased()
        let barcode = product.barcode?.lowercased() ?? ""

        if !barcode.isEmpty && (needle == barcode || barcode.contains(needle) || needle.contains(barcode)) {
            return 0.96
        }
        if name.contains(needle) || sku.contains(needle) {
            let ratio = Double(needle.count) / Double(max(name.count, 1))
            return min(0.92, 0.55 + ratio * 0.35)
        }

        let textTokens = Set(needle.split(separator: " ").map(String.init).filter { $0.count > 2 })
        let nameTokens = Set(name.split(separator: " ").map(String.init).filter { $0.count > 2 })
        let overlap = textTokens.intersection(nameTokens).count
        if overlap > 0 {
            return min(0.88, 0.35 + Double(overlap) * 0.18)
        }
        return 0
    }
}
