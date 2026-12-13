import Foundation

/// An OCR line must identify one product unambiguously. Package sizes and common
/// words shared by unrelated items are insufficient evidence.
enum CatalogLabelMatcher {
    static func uniqueProduct(lines: [String], in products: [InventoryProduct]) -> InventoryProduct? {
        func normalize(_ value: String) -> String {
            value.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).joined(separator: " ")
        }
        let observed = Set(lines.map(normalize).filter { $0.count >= 3 })
        let matches = products.filter { product in
            let name = normalize(product.name)
            let identifiers = [product.sku, product.barcode ?? ""].map(normalize)
            // Allow omitted packaging details after an explicit dash separator.
            let title = normalize(product.name.components(separatedBy: " — ")[0])
            return observed.contains(name) ||
                (title.contains(" ") && observed.contains(title)) ||
                identifiers.contains(where: observed.contains)
        }
        return matches.count == 1 ? matches.first : nil
    }
}
