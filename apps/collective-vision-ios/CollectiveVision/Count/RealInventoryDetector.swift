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

    private let store: InventoryStore
    /// Sequence plus a FramePrivacyGate ReleasedFrame. Nil fails closed.
    private let frameProvider: () -> (Int, ReleasedFrame)?
    private let productsProvider: () -> [InventoryProduct]
    private let textRecognizer = ProductLabelTextRecognizer()

    init(frameProvider: @escaping () -> (Int, ReleasedFrame)?, productsProvider: @escaping () -> [InventoryProduct], store: InventoryStore) {
        self.store = store
        self.frameProvider = frameProvider
        self.productsProvider = productsProvider
    }

    private(set) var suggestions: [String: Int] = [:]
    private(set) var drafts: [String: ScanDraft] = [:]
    private var references: [VisualReference]?
    func catalogChanged() {
        pending.removeAll()
        references = nil
        suggestions = [:]
    }

    private var counter = LiveShelfCounter()
    private var associator = DetectionTrackAssociator()
    private var sessionLedger = SessionInstanceLedger()

    func sessionTotals() -> [String: Int] { sessionLedger.totals }
    private var pending: [Detection] = []
    #if DEBUG
    private var lastSummary = ""
    #endif
    private var lastFrame = -1
    private let inference = ShelfInference()

    func reset(for location: StorageLocation) {
        drafts = [:]
        counter = LiveShelfCounter()
        associator.reset()
        sessionLedger.reset()
        catalogChanged()
        lastFrame = -1
        #if DEBUG
        lastSummary = ""
        #endif
    }

    func nextDetection(in location: StorageLocation) async throws -> Detection? {
        try Task.checkCancellation()
        if !pending.isEmpty { return pending.removeFirst() }
        // A blank frame is normal while the worker moves between shelves. The
        // count-session loop keeps polling until paused/stopped by the worker.
        try await Task.sleep(for: .milliseconds(700))
        try Task.checkCancellation()

        // Only a ReleasedFrame from FramePrivacyGate is readable. Anything else fails closed.
        guard let (frameNumber, released) = frameProvider(), frameNumber > lastFrame,
              released.cgImage != nil else { return nil }
        lastFrame = frameNumber
        let products = productsProvider()
        let labels = (try? barcodeLabels(in: released, products: products)) ?? []
        var objects: [LiveShelfCounter.Object] = []
        if references == nil {
            var learned: [VisualReference] = []
            for product in products {
                let folder = store.referenceFolder(for: product.id)
                let original = try? Data(contentsOf: folder.appendingPathComponent("vision-v2.bin"))
                let def = product.profile(nil)
                for data in [original, def.fingerprint].compactMap({ $0 }) + def.looks.compactMap(\.fingerprint) {
                    learned.append(.init(name: product.name, data: data, isBox: def.unit == "box", identity: product.id))
                }
                for pack in product.packages ?? [] {
                    let profile = product.profile(pack.id)
                    for data in [profile.fingerprint].compactMap({ $0 }) + profile.looks.compactMap(\.fingerprint) {
                        learned.append(.init(name: "\(product.name) · \(pack.size)-pack", data: data, isBox: true, identity: pack.id))
                    }
                }
            }
            references = learned
        }
        let catalog = references ?? []
        var possible: [String: Int] = [:]
        objects = try await inference.objects(in: released)
        let shelfObjects = objects.filter { $0.category != DetectionTrackAssociator.personCategory }
        if !labels.isEmpty || !catalog.isEmpty {
            // Draft locally for new codes only. In a mixed scene require a
            // unique object around the barcode before extracting its appearance.
            // Person boxes are not product regions.
            for label in labels where label.identity.key.hasPrefix("barcode:") {
                let key = label.identity.key
                guard drafts[key] == nil, drafts.count < 100 else { continue }
                let hits = shelfObjects.filter { $0.bounds.intersectionOverUnion(with: label.bounds) > 0 }
                let region = hits.count == 1 ? hits[0].bounds : nil
                if let region {
                    guard labels.filter({ region.intersectionOverUnion(with: $0.bounds) > 0 }).count == 1 else { continue }
                } else if labels.count != 1 || !shelfObjects.isEmpty { continue }
                let draft = try? await ProductAppearance.draft(for: released, region: region)
                try Task.checkCancellation()
                drafts[key] = draft
                break
            }
            if !catalog.isEmpty {
                possible = await ProductAppearance.suggest(released, objects: shelfObjects, labels: labels, catalog: catalog)
            }
        }
        try Task.checkCancellation()
        suggestions = possible
        let associations = associator.observe(
            frame: frameNumber,
            boxes: objects.map { .init(category: $0.category, bounds: $0.bounds, confidence: $0.confidence) },
            evidence: labels.map { .init(bounds: $0.bounds, key: $0.identity.key, name: $0.identity.name, confidence: $0.identity.confidence) }
        )
        let reviews = associations.compactMap(\.reviewDetection)
        let sessionRows = sessionLedger.note(associations)
        // Shelf objects stay out of LiveShelfCounter here so a stable instance is counted once,
        // in the session ledger, and not again as an official movement.
        let identities = counter.process(frame: frameNumber, objects: [], labels: labels)
        pending = reviews + identities + sessionRows
        #if DEBUG
        let unmatched = pending.filter { $0.key.hasPrefix("barcode:") }.count
        let units = pending.compactMap(\.lowCount).reduce(0, +)
        let summary = "saved=\(products.count) reads=\(labels.count) unmatched=\(unmatched) boxes=\(objects.count) possible=\(possible.values.reduce(0, +)) unitsInRows=\(units)"
        if summary != lastSummary {
            NSLog("[LiveCount] %@", summary)
            lastSummary = summary
        }
        #endif
        if !pending.isEmpty { return pending.removeFirst() }

        // OCR matching needs a catalog to match against.
        guard !products.isEmpty else { return nil }

        let lines: [RecognizedProductLabelLine]
        do { lines = try textRecognizer.recognize(released) } catch { return nil }
        guard !lines.isEmpty else { return nil }

        guard let product = CatalogLabelMatcher.uniqueProduct(lines: lines.map(\.text), in: products) else { return nil }
        return Detection(key: Self.key(for: product), name: product.name, category: product.location,
                         lowCount: nil, highCount: nil, confidence: 0.9, evidence: .labelRecognized)
    }

    /// Stable list key for a product. SKU-based, so a catalog rebuilt with new UUIDs
    /// still refines the same row instead of adding a duplicate every frame.
    nonisolated static func key(for product: InventoryProduct) -> String { "sku:" + product.sku.lowercased() }

    private func barcodeLabels(in frame: ReleasedFrame,
                               products: [InventoryProduct]) throws -> [LiveShelfCounter.Label] {
        guard let cgImage = frame.cgImage else { return [] }
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.ean13, .ean8, .upce, .code128, .qr]
        try VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:]).perform([request])
        return (request.results ?? []).compactMap { observation in
            guard let code = observation.payloadStringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !code.isEmpty else { return nil }
            let matches = products.filter { $0.ownsCode(code) }
            let product = matches.count == 1 ? matches.first : nil
            let rect = observation.boundingBox
            var identity = Detection(key: product.map(Self.key(for:)) ?? "barcode:\(code)",
                name: product?.name ?? "Unverified barcode \(code)",
                category: product?.location ?? "Check catalog · review",
                lowCount: nil, highCount: nil, confidence: Double(observation.confidence),
                evidence: .labelRecognized)
            if let product, let pack = product.package(for: code) {
                identity = PackageScan(product: product, pack: pack).detection
            }
            return .init(bounds: .init(x: rect.minX, y: 1 - rect.maxY,
                                       width: rect.width, height: rect.height), identity: identity)
        }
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

/// Serialize model use off the UI thread. Dropped or late callbacks cannot supply
/// boxes to another frame, even if the worker cancels and restarts a session.
actor ShelfInference {
    private var detector: EfficientDetLiteObjectDetector?
    private var timestamp = 0
    private var response: AsyncStream<[LiveShelfCounter.Object]>.Continuation?

    private func receive(_ boxes: [LiveShelfCounter.Object], at time: Int) {
        guard time == timestamp else { return }
        response?.yield(boxes)
        response?.finish()
    }

    func objects(in frame: ReleasedFrame) async throws -> [LiveShelfCounter.Object] {
        if detector == nil {
            detector = try? EfficientDetLiteObjectDetector { [weak self] time, results in
                let boxes = results.compactMap { result -> LiveShelfCounter.Object? in
                    guard DetectionTrackAssociator.admits(result.category) else { return nil }
                    let b = result.normalizedBounds
                    return .init(bounds: .init(x: b.minX, y: b.minY, width: b.width, height: b.height),
                                 confidence: Double(result.confidence), category: result.category)
                }
                Task { await self?.receive(boxes, at: time) }
            }
        }
        guard let detector else { return [] }
        timestamp = max(timestamp + 1, Int(ProcessInfo.processInfo.systemUptime * 1000))
        let time = timestamp
        response?.finish()
        let (stream, continuation) = AsyncStream<[LiveShelfCounter.Object]>.makeStream()
        response = continuation
        let timeout = Task {
            try await Task.sleep(for: .seconds(1))
            continuation.finish()
        }
        defer {
            timeout.cancel()
            continuation.finish()
            if timestamp == time { response = nil }
        }
        do { try detector.detect(frame: frame, timestampMilliseconds: time) }
        catch { return [] }
        for await boxes in stream { return boxes }
        return []
    }
}
