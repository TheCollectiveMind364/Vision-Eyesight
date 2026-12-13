// Real item detector for live count.
// Samples the current glasses camera frame and matches barcode/OCR observations
// against the local inventory catalog. A label identifies a product, not its quantity.
// Frames are processed on-device and discarded; no image is uploaded or stored here.

import Foundation
import UIKit
import Vision

@MainActor
final class RealInventoryDetector: ItemDetector {
    var continuesUntilStopped: Bool { true }

    private let frameProvider: () -> ReleasedFrame?
    private let productsProvider: () -> [InventoryProduct]
    private let textRecognizer = ProductLabelTextRecognizer()

    /// Lowered for the Kroger test so common grocery labels surface more easily.
    private let matchThreshold: Double = 0.45

    init(frameProvider: @escaping () -> ReleasedFrame?, productsProvider: @escaping () -> [InventoryProduct]) {
        self.frameProvider = frameProvider
        self.productsProvider = productsProvider
    }

    func reset(for location: StorageLocation) {}

    func nextDetection(in location: StorageLocation) async throws -> Detection? {
        // A blank frame is normal while the worker moves between shelves. The
        // count-session loop keeps polling until paused/stopped by the worker.
        try await Task.sleep(for: .milliseconds(700))
        try Task.checkCancellation()

        // FrontLabelReader must take a ReleasedFrame from FramePrivacyGate, not a raw CGImage.
        guard let released = frameProvider(), let cgImage = released.cgImage else { return nil }
        let orientation = CGImagePropertyOrientation.up
        let products = productsProvider()

        if let barcodeMatch = try? detectBarcodeMatch(cgImage: cgImage, orientation: orientation, products: products) {
            return barcodeMatch
        }

        // OCR matching needs a catalog to match against.
        guard !products.isEmpty else { return nil }

        let lines: [RecognizedProductLabelLine]
        do { lines = try textRecognizer.recognize(cgImage: cgImage, orientation: orientation) } catch { return nil }
        guard !lines.isEmpty else { return nil }

        var best: (product: InventoryProduct, confidence: Double)?
        for line in lines {
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard text.count >= 3 else { continue }
            for product in products {
                let score = matchScore(text: text, product: product)
                if score > (best?.confidence ?? 0) { best = (product, score) }
            }
        }
        guard let match = best, match.confidence >= matchThreshold else { return nil }

        return Detection(
            key: Self.key(for: match.product),
            name: match.product.name,
            category: match.product.location,
            lowCount: nil,
            highCount: nil,
            confidence: match.confidence,
            evidence: .labelRecognized
        )
    }

    /// Stable list key for a product. SKU-based, so a catalog rebuilt with new UUIDs
    /// still refines the same row instead of adding a duplicate every frame.
    nonisolated static func key(for product: InventoryProduct) -> String { "sku:" + product.sku.lowercased() }

    private func detectBarcodeMatch(cgImage: CGImage, orientation: CGImagePropertyOrientation, products: [InventoryProduct]) throws -> Detection? {
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.ean13, .ean8, .upce, .code128, .qr]
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
        try handler.perform([request])
        guard let results = request.results else { return nil }

        for observation in results {
            guard let payload = observation.payloadStringValue, !payload.isEmpty else { continue }
            let code = payload.trimmingCharacters(in: .whitespacesAndNewlines)
            if let product = products.first(where: { $0.barcode == code || $0.sku == code }) {
                return Detection(
                    key: Self.key(for: product),
                    name: product.name,
                    category: product.location,
                    lowCount: nil,
                    highCount: nil,
                    confidence: 0.98,
                    evidence: .labelRecognized
                )
            }
            // Barcode not in the catalog: list it for review so the scan is visible.
            // Identity evidence only; no quantity, and nothing is written to inventory.
            return Detection(
                key: "barcode:\(code)",
                name: "Unknown barcode \(code)",
                category: "Not in catalog · review",
                lowCount: nil,
                highCount: nil,
                confidence: 0.90,
                evidence: .labelRecognized
            )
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
        if overlap > 0 { return min(0.88, 0.35 + Double(overlap) * 0.18) }
        return 0
    }
}

extension CGImagePropertyOrientation {
    /// Maps UIKit image orientation to the orientation Vision expects.
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
