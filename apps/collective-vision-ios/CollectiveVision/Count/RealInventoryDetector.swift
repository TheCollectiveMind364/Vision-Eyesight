// Real item detector for live count.
// Samples the current glasses camera frame, runs on-device OCR, and matches
// recognized text against the local inventory catalog. Frames are discarded
// immediately. Nothing is uploaded or stored. This is a preliminary visual
// estimate only; a human must still confirm.

import Foundation
import UIKit

@MainActor
final class RealInventoryDetector: ItemDetector {
    private let frameProvider: () -> UIImage?
    private let productsProvider: () -> [InventoryProduct]
    private let recognizer = ProductLabelTextRecognizer()

    /// Minimum confidence to surface a match. Tuned for label text.
    private let matchThreshold: Double = 0.55

    init(frameProvider: @escaping () -> UIImage?, productsProvider: @escaping () -> [InventoryProduct]) {
        self.frameProvider = frameProvider
        self.productsProvider = productsProvider
    }

    func reset(for location: StorageLocation) {
        // No per-location state needed for label matching.
    }

    func nextDetection(in location: StorageLocation) async throws -> Detection? {
        // Throttle so we do not burn battery or flood the list.
        try await Task.sleep(for: .milliseconds(800))

        guard let image = frameProvider(),
              let cgImage = image.cgImage else {
            return nil
        }

        let lines: [RecognizedProductLabelLine]
        do {
            lines = try recognizer.recognize(cgImage: cgImage)
        } catch {
            return nil
        }

        let products = productsProvider()
        guard !products.isEmpty, !lines.isEmpty else { return nil }

        // Prefer the strongest single match in this frame.
        var best: (product: InventoryProduct, confidence: Double, matchedText: String)?

        for line in lines {
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard text.count >= 3 else { continue }

            for product in products {
                let score = matchScore(text: text, product: product)
                if score > (best?.confidence ?? 0) {
                    best = (product, score, text)
                }
            }
        }

        guard let match = best, match.confidence >= matchThreshold else {
            return nil
        }

        // One visible unit assumed when a label is recognized. Human refines the count.
        return Detection(
            key: match.product.id.uuidString,
            name: match.product.name,
            category: match.product.location,
            lowCount: 1,
            highCount: 1,
            confidence: match.confidence,
            evidence: .labelRecognized
        )
    }

    /// Simple, transparent scoring. Higher when the recognized text appears in the product name or SKU.
    private func matchScore(text: String, product: InventoryProduct) -> Double {
        let needle = text.lowercased()
        let name = product.name.lowercased()
        let sku = product.sku.lowercased()
        let barcode = product.barcode?.lowercased() ?? ""

        if !barcode.isEmpty && (needle == barcode || barcode.contains(needle) || needle.contains(barcode)) {
            return 0.95
        }
        if name.contains(needle) || sku.contains(needle) {
            let ratio = Double(needle.count) / Double(max(name.count, 1))
            return min(0.9, 0.6 + ratio * 0.3)
        }
        // Token overlap for multi-word labels.
        let textTokens = Set(needle.split(separator: " ").map(String.init))
        let nameTokens = Set(name.split(separator: " ").map(String.init))
        let overlap = textTokens.intersection(nameTokens).count
        if overlap > 0 {
            return min(0.85, 0.4 + Double(overlap) * 0.15)
        }
        return 0
    }
}
