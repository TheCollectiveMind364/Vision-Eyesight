import Foundation

/// Square payload models contain no credentials. OAuth tokens and API secrets
/// must remain on a trusted backend, never in the iOS app or local preferences.
struct SquareCatalogVariation: Codable, Equatable, Identifiable {
    let id: String // Square CatalogItemVariation ID
    let itemID: String
    let itemName: String
    let variationName: String?
    let sku: String?
    let barcode: String?
    let locationID: String
    let locationName: String
    let description: String?
    let quantity: Int?
}

struct SquareCatalogImportCandidate: Equatable {
    let squareVariationID: String
    let name: String
    let sku: String
    let barcode: String?
    let location: String
    let description: String?
    let quantity: Int?
}

enum SquareImportAction: String {
    case create
    case updateMatched
    case unchanged
    case needsReview
}

struct SquareImportDecision: Identifiable {
    let candidate: SquareCatalogImportCandidate
    let action: SquareImportAction
    let matchedLocalProductID: UUID?
    let reason: String

    var id: String { candidate.squareVariationID }
}

/// Creates a review plan only; it never mutates the local inventory.
func previewSquareCatalogImport(
    localProducts: [InventoryProduct],
    squareVariations: [SquareCatalogVariation]
) -> [SquareImportDecision] {
    squareVariations.map { variation in
        let sku = variation.sku?.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedSKU = (sku?.isEmpty == false ? sku! : variation.id)
        let barcode = variation.barcode?.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidate = SquareCatalogImportCandidate(
            squareVariationID: variation.id,
            name: [variation.itemName, variation.variationName]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " — "),
            sku: normalizedSKU,
            barcode: barcode?.isEmpty == false ? barcode : nil,
            location: variation.locationName,
            description: variation.description,
            quantity: variation.quantity
        )
        let skuMatches = localProducts.filter { $0.sku.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(normalizedSKU) == .orderedSame }
        let barcodeMatches = candidate.barcode.map { code in
            localProducts.filter { ($0.barcode ?? "").caseInsensitiveCompare(code) == .orderedSame }
        } ?? []
        let matches = Dictionary(grouping: skuMatches + barcodeMatches, by: \.id).compactMap { $0.value.first }
        if matches.count > 1 {
            return SquareImportDecision(candidate: candidate, action: .needsReview, matchedLocalProductID: nil, reason: "SKU and barcode point to different local products.")
        }
        if let match = matches.first {
            let unchanged = match.name == candidate.name
                && match.sku.caseInsensitiveCompare(candidate.sku) == .orderedSame
                && match.barcode == candidate.barcode
                && match.location == candidate.location
                && match.description == candidate.description
                && (candidate.quantity == nil || match.quantity == candidate.quantity)
            return SquareImportDecision(
                candidate: candidate,
                action: unchanged ? .unchanged : .updateMatched,
                matchedLocalProductID: match.id,
                reason: unchanged ? "Product and quantity already match Square." : "Matched by SKU or barcode. Review fields and stock before applying."
            )
        }
        return SquareImportDecision(candidate: candidate, action: .create, matchedLocalProductID: nil, reason: "No local SKU or barcode match. Review before creating.")
    }
}

enum SquareLinkState: String, Codable {
    case notConnected, connecting, connected, reauthRequired, error
}

struct SquareConnectionSummary: Codable, Equatable {
    var state: SquareLinkState = .notConnected
    var merchantName: String?
    var locationNames: [String] = []
    var lastCatalogSync: Date?
    var lastInventorySync: Date?
}
