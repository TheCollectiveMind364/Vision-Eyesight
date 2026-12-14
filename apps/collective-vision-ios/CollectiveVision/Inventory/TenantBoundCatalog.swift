import Foundation

/// Matching interface from Privacy Guardian draft PR #103
/// (`docs/privacy/LOCAL_TENANT_BINDING_PLAN.md` section 8). That plan is not on main.
/// These types match its signatures. When #103 lands, keep this file aligned with it.
///
/// Reads only `Shops/business-<lowercase-uuid>/collective-inventory.json`.
/// A nil context, or a tenant id that is not the context's tenant, is refused and
/// opens no directory. The legacy device-global store is never read. Neither method
/// writes a file, inserts a product, or changes a quantity. The Smith's seed is not used.

enum TenantRole: String, Equatable, Sendable {
    case staff, manager, owner
}

struct TenantContext: Equatable, Sendable {
    let userId: UUID
    let tenantId: UUID
    let role: TenantRole

    static func from(userId: UUID?, business: TenantMembership?) -> TenantContext? {
        guard let userId, let business, business.active,
              let role = TenantRole(rawValue: business.role) else { return nil }
        return TenantContext(userId: userId, tenantId: business.tenantId, role: role)
    }
}

struct BarcodeCatalogMatch: Equatable, Sendable {
    var productId: UUID?
    var refused: Bool
}

struct LabelCatalogCandidate: Equatable, Sendable {
    var productId: UUID
    var score: Double
}

struct LabelCatalogMatch: Equatable, Sendable {
    var candidates: [LabelCatalogCandidate]
    var refused: Bool
}

protocol TenantBoundCatalog: Sendable {
    func matchBarcode(rawValue: String, tenantId: UUID, context: TenantContext?) -> BarcodeCatalogMatch
    func matchLabelLines(lines: [String], tenantId: UUID, context: TenantContext?) -> LabelCatalogMatch
}

enum BusinessCatalogPath {
    static func inventoryFile(tenantId: UUID) -> String {
        "Shops/business-\(tenantId.uuidString.lowercased())/collective-inventory.json"
    }

    static func isBusinessInventoryFile(_ relativePath: String) -> Bool {
        guard !relativePath.contains(".."), !relativePath.contains("\\") else { return false }
        let pattern = #"^Shops/business-[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/collective-inventory\.json$"#
        return relativePath.range(of: pattern, options: .regularExpression) != nil
    }
}

protocol TenantInventoryBytes: Sendable {
    func readIfPresent(relativePath: String) -> Data?
}

final class MemoryTenantInventoryBytes: TenantInventoryBytes, @unchecked Sendable {
    var files: [String: Data]
    private(set) var openedPaths: [String] = []
    private(set) var rejectedPaths: [String] = []

    init(files: [String: Data] = [:]) {
        self.files = files
    }

    func readIfPresent(relativePath: String) -> Data? {
        guard BusinessCatalogPath.isBusinessInventoryFile(relativePath) else {
            rejectedPaths.append(relativePath)
            return nil
        }
        openedPaths.append(relativePath)
        return files[relativePath]
    }
}

final class RootedTenantInventoryBytes: TenantInventoryBytes, @unchecked Sendable {
    let root: URL
    private(set) var openedPaths: [String] = []
    private(set) var rejectedPaths: [String] = []

    init(root: URL) {
        self.root = root
    }

    func readIfPresent(relativePath: String) -> Data? {
        guard BusinessCatalogPath.isBusinessInventoryFile(relativePath) else {
            rejectedPaths.append(relativePath)
            return nil
        }
        let url = root.appendingPathComponent(relativePath)
        guard let rootCanonical = try? root.resolvingSymlinksInPath(),
              let fileCanonical = try? url.resolvingSymlinksInPath(),
              fileCanonical.path.hasPrefix(rootCanonical.path + "/") else {
            rejectedPaths.append(relativePath)
            return nil
        }
        openedPaths.append(relativePath)
        return try? Data(contentsOf: url)
    }
}

struct ApplicationSupportTenantInventoryBytes: TenantInventoryBytes {
    /// Same rules as `RootedTenantInventoryBytes` (path pattern plus the resolved-path
    /// containment check), rooted at Application Support.
    func readIfPresent(relativePath: String) -> Data? {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return RootedTenantInventoryBytes(root: root).readIfPresent(relativePath: relativePath)
    }
}

struct FileTenantBoundCatalog: TenantBoundCatalog {
    var bytes: any TenantInventoryBytes

    func matchBarcode(rawValue: String, tenantId: UUID, context: TenantContext?) -> BarcodeCatalogMatch {
        guard gateAllows(tenantId: tenantId, context: context) else {
            return BarcodeCatalogMatch(productId: nil, refused: true)
        }
        let needle = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return BarcodeCatalogMatch(productId: nil, refused: false) }
        return BarcodeCatalogMatch(productId: uniqueBarcodeOrSku(in: readProducts(tenantId), rawValue: needle), refused: false)
    }

    func matchLabelLines(lines: [String], tenantId: UUID, context: TenantContext?) -> LabelCatalogMatch {
        guard gateAllows(tenantId: tenantId, context: context) else {
            return LabelCatalogMatch(candidates: [], refused: true)
        }
        let usable = lines.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !usable.isEmpty else { return LabelCatalogMatch(candidates: [], refused: false) }
        return LabelCatalogMatch(candidates: rankLabelLines(readProducts(tenantId), lines: usable), refused: false)
    }

    func productLabels(tenantId: UUID, context: TenantContext?) -> [UUID: String] {
        guard gateAllows(tenantId: tenantId, context: context) else { return [:] }
        return Dictionary(uniqueKeysWithValues: readProducts(tenantId).map { ($0.id, $0.name) })
    }

    private func gateAllows(tenantId: UUID, context: TenantContext?) -> Bool {
        guard let context else { return false }
        return context.tenantId == tenantId
    }

    private func readProducts(_ tenantId: UUID) -> [CatalogProduct] {
        let relative = BusinessCatalogPath.inventoryFile(tenantId: tenantId)
        guard let data = bytes.readIfPresent(relativePath: relative) else { return [] }
        return catalogProducts(from: data)
    }
}

struct CatalogProduct: Equatable, Sendable {
    var id: UUID
    var name: String
    var sku: String
    var barcode: String?
}

func uniqueBarcodeOrSku(in products: [CatalogProduct], rawValue: String) -> UUID? {
    let needle = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !needle.isEmpty else { return nil }
    let hits = products.filter { product in
        let barcode = product.barcode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let sku = product.sku.trimmingCharacters(in: .whitespacesAndNewlines)
        let barcodeHit = !barcode.isEmpty && barcode.caseInsensitiveCompare(needle) == .orderedSame
        let skuHit = !sku.isEmpty && sku.caseInsensitiveCompare(needle) == .orderedSame
        return barcodeHit || skuHit
    }
    return hits.count == 1 ? hits[0].id : nil
}

let labelScoreFloor = 0.45

func rankLabelLines(_ products: [CatalogProduct], lines: [String]) -> [LabelCatalogCandidate] {
    products.compactMap { product in
        let score = labelMatchScore(lines: lines, product: product)
        guard score >= labelScoreFloor else { return nil }
        return LabelCatalogCandidate(productId: product.id, score: score)
    }
    .sorted { lhs, rhs in
        if lhs.score != rhs.score { return lhs.score > rhs.score }
        return lhs.productId.uuidString.lowercased() < rhs.productId.uuidString.lowercased()
    }
}

/// OCR evidence only. The score never reaches 1, which is reserved for a unique barcode hit.
func labelMatchScore(lines: [String], product: CatalogProduct) -> Double {
    var best = 0.0
    let name = product.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    let sku = product.sku.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    let barcode = product.barcode?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
    for raw in lines {
        let line = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard line.count >= 3 else { continue }
        let score: Double
        if name.count >= 3 && line == name {
            score = 0.92
        } else if sku.count >= 2 && line == sku {
            score = 0.90
        } else if barcode.count >= 4 && line == barcode {
            score = 0.88
        } else if name.count >= 3 && line.count >= 4 && (name.contains(line) || line.contains(name)) {
            score = min(0.90, 0.55 + (Double(line.count) / Double(name.count)) * 0.35)
        } else {
            let textTokens = Set(line.split(separator: " ").map(String.init).filter { $0.count > 2 })
            let nameTokens = Set(name.split(separator: " ").map(String.init).filter { $0.count > 2 })
            let overlap = textTokens.intersection(nameTokens).count
            score = overlap > 0 ? min(0.85, 0.35 + Double(overlap) * 0.18) : 0
        }
        if score > best { best = score }
    }
    return best
}

func catalogProducts(from data: Data) -> [CatalogProduct] {
    guard let json = try? JSONSerialization.jsonObject(with: data) else { return [] }
    let rows: [Any]
    if let object = json as? [String: Any], let products = object["products"] as? [Any] {
        rows = products
    } else if let array = json as? [Any] {
        rows = array
    } else {
        return []
    }
    return rows.compactMap { row in
        guard let object = row as? [String: Any] else { return nil }
        if (object["isArchived"] as? Bool) == true { return nil }
        guard let idText = object["id"] as? String, let id = UUID(uuidString: idText) else { return nil }
        guard let name = (object["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty,
              let sku = (object["sku"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !sku.isEmpty else {
            return nil
        }
        let barcode = (object["barcode"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedBarcode = (barcode?.isEmpty == false) ? barcode : nil
        return CatalogProduct(id: id, name: name, sku: sku, barcode: cleanedBarcode)
    }
}
