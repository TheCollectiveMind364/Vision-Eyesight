// Data for a live count session. Follows the "preliminary visual inventory estimate"
// rules in docs/utah_ice_cream_inventory_app.md section 3: every item carries a
// confidence and an evidence label, and hidden stock is unknown, never guessed.

import Foundation

struct StorageLocation: Identifiable, Hashable {
    enum Kind: String { case freezer = "Freezer", counterFreezer = "Counter freezer", dryStorage = "Dry storage", closet = "Storage closet", aisle = "Aisle", dairy = "Dairy", wholeStore = "Whole Store" }

    let id: String
    let name: String
    let kind: Kind

    /// Initial location register from docs/utah_ice_cream_inventory_app.md section 14.
    /// Conceptual only; the real shop must be walked and mapped.
    static let utahParlor: [StorageLocation] = [
        .init(id: "FRZ-01", name: "Freezer 1", kind: .freezer),
        .init(id: "FRZ-02", name: "Freezer 2", kind: .freezer),
        .init(id: "FRZ-03", name: "Freezer 3", kind: .freezer),
        .init(id: "FRZ-04", name: "Freezer 4", kind: .freezer),
        .init(id: "CTR-FRZ-01", name: "Counter Freezer 1", kind: .counterFreezer),
        .init(id: "CTR-FRZ-02", name: "Counter Freezer 2", kind: .counterFreezer),
        .init(id: "DRY-01", name: "Dry Storage Room 1", kind: .dryStorage),
        .init(id: "DRY-02", name: "Dry Storage Room 2", kind: .dryStorage),
        .init(id: "CLST-01", name: "Storage Closet", kind: .closet),
    ]

    /// Grocery / Kroger-friendly locations for the live test.
    static let grocery: [StorageLocation] = [
        .init(id: "AISLE-01", name: "Aisle", kind: .aisle),
        .init(id: "FRZ-GROC", name: "Freezer", kind: .freezer),
        .init(id: "DAIRY-01", name: "Dairy", kind: .dairy),
        .init(id: "DRY-GROC", name: "Dry Grocery", kind: .dryStorage),
    ]

    /// Default for the recognition test — no aisle selection required.
    static let wholeStore = StorageLocation(id: "WHOLE-STORE", name: "Whole Store", kind: .wholeStore)

    static var allForTest: [StorageLocation] { [wholeStore] + grocery + utahParlor }
}

/// How the estimate was reached. Wording matches the Utah spec's evidence labels.
enum Evidence: String, CaseIterable {
    case visuallyCounted = "Visually counted"
    case labelRecognized = "Label recognized"
    case partiallyObscured = "Partially obscured"
    case notObservable = "Not observable"
}

/// One observation from the detector. The same `key` seen again refines the item.
struct Detection: Equatable {
    let key: String
    let name: String
    let category: String
    /// Visible units. Nil when the camera can't count them.
    let lowCount: Int?
    let highCount: Int?
    let confidence: Double
    let evidence: Evidence
    var requiresRecount = false
    var package: PackageScan? = nil
}

/// An item on the live inventory list, built up as detections arrive.
struct DetectedItem: Identifiable, Equatable {
    let id: String
    var name: String
    var category: String
    var lowCount: Int?
    var highCount: Int?
    var confidence: Double
    var evidence: Evidence
    var timesSeen: Int
    var lastUpdated: Date

    /// Recognized by barcode or label, but not counted. Identity is not quantity
    /// (docs/inventory/PHYSICAL_OBJECT_OBSERVATION_CONTRACT.md), so these are
    /// listed for review with "Count needed" instead of a guessed number.
    var isIdentifiedOnly: Bool { evidence == .labelRecognized && lowCount == nil }

    /// Not seen well enough to identify or count (hidden or closed stock).
    var isUnknown: Bool { evidence == .notObservable || (lowCount == nil && !isIdentifiedOnly) }

    var countText: String {
        guard let low = lowCount else { return evidence == .labelRecognized ? "Count needed" : "Unknown" }
        if let high = highCount, high != low { return "\(low)–\(high)" }
        return "\(low)"
    }

    var confidenceText: String {
        let percent = Int((confidence * 100).rounded())
        let level = confidence >= 0.85 ? "High" : confidence >= 0.6 ? "Medium" : "Low"
        return "\(level) · \(percent)%"
    }
}
