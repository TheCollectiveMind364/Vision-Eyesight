// Store recognition test (Dec 13, 2026 Smith's Woods Cross): which test-catalog
// products did the camera identify during this count? Identity only: this report
// never claims quantities and is never written to inventory or synced.

import Foundation

struct RecognitionTestReport: Equatable {
    struct Entry: Equatable, Identifiable {
        let product: InventoryProduct
        /// The live-count row for this product, if the camera identified it.
        let sighting: DetectedItem?
        var id: UUID { product.id }
        var found: Bool { sighting != nil }
    }

    let entries: [Entry]
    /// Barcodes read that aren't in the catalog (useful for adding real UPCs later).
    let unknownBarcodes: [DetectedItem]
    let otherItems: [DetectedItem]

    var foundCount: Int { entries.filter(\.found).count }
    var total: Int { entries.count }
    var found: [Entry] { entries.filter(\.found) }
    var missing: [Entry] { entries.filter { !$0.found } }

    init(catalog: [InventoryProduct], items: [DetectedItem]) {
        let byKey = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        entries = catalog.map { Entry(product: $0, sighting: byKey[RealInventoryDetector.key(for: $0)]) }
        let catalogKeys = Set(catalog.map(RealInventoryDetector.key(for:)))
        unknownBarcodes = items.filter { $0.id.hasPrefix("barcode:") }
        otherItems = items.filter { !catalogKeys.contains($0.id) && !$0.id.hasPrefix("barcode:") }
    }

    /// Plain-text results to share from the store. No images, no location, no account data.
    func shareText(date: Date, duration: TimeInterval, quality: String?) -> String {
        var lines: [String] = []
        lines.append("Collective Vision — store recognition test")
        lines.append(date.formatted(date: .abbreviated, time: .shortened))
        lines.append("Found \(foundCount) of \(total) test-catalog products · \(Duration.seconds(duration).formatted(.time(pattern: .minuteSecond))) active")
        if let quality { lines.append("Video quality: \(quality)") }
        lines.append("Identity only: no quantities were counted or saved.")
        lines.append("")
        lines.append("FOUND (\(found.count))")
        for entry in found {
            guard let s = entry.sighting else { continue }
            let how = s.confidence >= 0.97 ? "barcode" : "label"
            lines.append("✓ \(entry.product.name) — \(how), \(Int((s.confidence * 100).rounded()))%, seen \(s.timesSeen)×")
        }
        lines.append("")
        lines.append("NOT FOUND (\(missing.count))")
        for entry in missing { lines.append("✗ \(entry.product.name)") }
        if !unknownBarcodes.isEmpty {
            lines.append("")
            lines.append("BARCODES NOT IN CATALOG (\(unknownBarcodes.count))")
            for item in unknownBarcodes { lines.append("• \(item.id.dropFirst("barcode:".count)) — seen \(item.timesSeen)×") }
        }
        if !otherItems.isEmpty {
            lines.append("")
            lines.append("OTHER MATCHES (\(otherItems.count))")
            for item in otherItems { lines.append("• \(item.name)") }
        }
        return lines.joined(separator: "\n")
    }
}
