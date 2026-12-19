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

    private let frameProvider: () -> UIImage?
    private let productsProvider: () -> [InventoryProduct]
    private var samples = RepeatedCode()
    private weak var lastImage: UIImage?
    private let textRecognizer = ProductLabelTextRecognizer()

    init(frameProvider: @escaping () -> UIImage?, productsProvider: @escaping () -> [InventoryProduct]) {
        self.frameProvider = frameProvider
        self.productsProvider = productsProvider
    }

    func reset(for location: StorageLocation) {
        samples = RepeatedCode()
        lastImage = nil
    }

    func nextDetection(in location: StorageLocation) async throws -> Detection? {
        // A blank frame is normal while the worker moves between shelves. The
        // count-session loop keeps polling until paused/stopped by the worker.
        try await Task.sleep(for: .milliseconds(700))
        try Task.checkCancellation()

        guard let image = frameProvider(), let cgImage = image.cgImage else {
            reset(for: location)
            return nil
        }
        guard lastImage !== image else { return nil }
        lastImage = image
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        let products = productsProvider()

        let codes = VNDetectBarcodesRequest()
        codes.symbologies = [.ean13, .ean8, .upce, .code128, .qr]
        do { try VNImageRequestHandler(cgImage: cgImage, orientation: orientation).perform([codes]) }
        catch { samples = RepeatedCode(); return nil }
        guard let results = codes.results else { samples = RepeatedCode(); return nil }
        if !results.isEmpty { return detectBarcodeMatch(results, products: products) }
        samples = RepeatedCode()

        // OCR matching needs a catalog to match against.
        guard !products.isEmpty else { return nil }

        let lines: [RecognizedProductLabelLine]
        do { lines = try textRecognizer.recognize(cgImage: cgImage, orientation: orientation) } catch { return nil }
        guard !lines.isEmpty else { return nil }

        // A partial brand or shared package description cannot identify a variant.
        let words = lines.map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let whole = words.joined(separator: " ").lowercased()
        guard whole.count >= 3, whole.contains(where: \.isLetter) else { return nil }
        let matches = products.filter {
            let parts = $0.name.lowercased().components(separatedBy: " — ")
            return $0.name.lowercased() == whole || (parts.count == 2 && parts[0] == whole &&
                ["1 bottle", "1 can", "1 box", "1 jar", "1 bag", "1 unit"].contains(parts[1]))
        }
        guard !products.contains(where: {
            let name = $0.name.lowercased()
            return name.hasPrefix(whole + " ") && !name.hasPrefix(whole + " — 1 ")
        }) else { return nil }
        guard matches.count == 1, let product = matches.first else { return nil }
        return Detection(
            key: Self.key(for: product),
            name: product.name,
            category: product.location,
            lowCount: nil,
            highCount: nil,
            confidence: 0.9,
            evidence: .labelRecognized
        )
    }

    /// Stable list key for a product. SKU-based, so a catalog rebuilt with new UUIDs
    /// still refines the same row instead of adding a duplicate every frame.
    nonisolated static func key(for product: InventoryProduct) -> String { "sku:" + product.sku.lowercased() }

    private func detectBarcodeMatch(_ results: [VNBarcodeObservation], products: [InventoryProduct]) -> Detection? {
        // Never select the first item on a shelf or fall through to label text on conflict.
        guard results.count == 1, let observation = results.first,
              let payload = observation.payloadStringValue else { samples = RepeatedCode(); return nil }
        let code = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        if observation.symbology == .ean13 {
            guard code.utf8.count == 13 else { samples = RepeatedCode(); return nil }
            guard samples.read(code, now: ProcessInfo.processInfo.systemUptime) else { return nil }
        } else {
            samples = RepeatedCode()
        }
        guard !code.isEmpty else { return nil }
        let retail = observation.symbology == .ean13 && code.utf8.count == 13
        if let product = RetailCode.unique(products, value: code, allowAliases: retail,
                                           barcode: { $0.barcode }, sku: { $0.sku }) {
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
