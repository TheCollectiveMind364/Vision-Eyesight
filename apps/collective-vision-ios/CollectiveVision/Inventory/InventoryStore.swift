import Foundation

private struct InventorySnapshot: Codable {
    var products: [InventoryProduct]
    var movements: [InventoryMovement]
    var pendingApprovals: [PendingInventoryApproval]
    var approvalHistory: [InventoryApprovalRecord]
    var approvalPolicy: InventoryApprovalPolicy

    enum CodingKeys: String, CodingKey { case products, movements, pendingApprovals, approvalHistory, approvalPolicy }
    init(products: [InventoryProduct], movements: [InventoryMovement],
         pendingApprovals: [PendingInventoryApproval] = [],
         approvalHistory: [InventoryApprovalRecord] = [],
         approvalPolicy: InventoryApprovalPolicy = InventoryApprovalPolicy()) {
        self.products = products
        self.movements = movements
        self.pendingApprovals = pendingApprovals
        self.approvalHistory = approvalHistory
        self.approvalPolicy = approvalPolicy
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        products = try c.decode([InventoryProduct].self, forKey: .products)
        movements = try c.decodeIfPresent([InventoryMovement].self, forKey: .movements) ?? []
        pendingApprovals = try c.decodeIfPresent([PendingInventoryApproval].self, forKey: .pendingApprovals) ?? []
        approvalHistory = try c.decodeIfPresent([InventoryApprovalRecord].self, forKey: .approvalHistory) ?? []
        approvalPolicy = try c.decodeIfPresent(InventoryApprovalPolicy.self, forKey: .approvalPolicy) ?? InventoryApprovalPolicy()
    }
}

/// Local JSON storage with compatibility for the original product-array format.
struct InventoryStore {
    private let fileURL: URL

    init(fileManager: FileManager = .default) {
        self.fileURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("collective-inventory.json")
    }

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    func load() throws -> [InventoryProduct]? {
        try loadSnapshot()?.products
    }

    func loadSnapshot() throws -> (products: [InventoryProduct], movements: [InventoryMovement], pendingApprovals: [PendingInventoryApproval], approvalHistory: [InventoryApprovalRecord], approvalPolicy: InventoryApprovalPolicy)? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let snapshot = try? decoder.decode(InventorySnapshot.self, from: data) {
            return (snapshot.products, snapshot.movements, snapshot.pendingApprovals, snapshot.approvalHistory, snapshot.approvalPolicy)
        }
        let legacyProducts = try decoder.decode([InventoryProduct].self, from: data)
        return (legacyProducts, [], [], [], InventoryApprovalPolicy())
    }

    func save(_ products: [InventoryProduct]) throws {
        try save(products, movements: [])
    }

    func save(_ products: [InventoryProduct], movements: [InventoryMovement], pendingApprovals: [PendingInventoryApproval] = [], approvalHistory: [InventoryApprovalRecord] = [], approvalPolicy: InventoryApprovalPolicy = InventoryApprovalPolicy()) throws {
        if let previous = try load() {
            let byID = Dictionary(products.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            for old in previous {
                if let updated = byID[old.id] { try updated.validateUpdate(from: old) }
                else if old.definition?.locked == true || old.packages?.contains(where: { $0.definition?.locked == true }) == true {
                    throw DefinitionError.locked
                }
            }
        }
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(InventorySnapshot(products: products, movements: movements, pendingApprovals: pendingApprovals, approvalHistory: approvalHistory, approvalPolicy: approvalPolicy))
        try data.write(to: fileURL, options: .atomic)
    }
}

extension InventoryStore {
    func referenceFolder(for id: UUID) -> URL {
        fileURL.deletingLastPathComponent().appendingPathComponent("ProductReferences", isDirectory: true)
            .appendingPathComponent(id.uuidString, isDirectory: true)
    }

    /// The UUID directory binds the original reference to the product even after a rename.
    /// Publish the catalog entry only after both files are complete.
    @MainActor
    func register(name: String, code: String, location: String, unit: String,
                  notes: String, fingerprint: Data?, priceCents: Int? = nil, lock: Bool = false) throws -> InventoryProduct {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let code = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !code.isEmpty, !unit.isEmpty else { throw RegistrationError.missing }
        let snapshot = try loadSnapshot()
        let existing = snapshot?.products ?? []
        guard !existing.contains(where: { $0.ownsCode(code) }) else {
            throw RegistrationError.duplicate
        }
        let id = UUID()
        let sku = "LOCAL-" + id.uuidString
        let detail = "1 unit = 1 \(unit)\n" + notes.trimmingCharacters(in: .whitespacesAndNewlines)
        var product = InventoryProduct(id: id, name: name, sku: sku, location: location,
                                       quantity: 0, barcode: code, description: detail)
        product.definition = ProductDefinition(locked: lock, priceCents: priceCents, unit: unit, notes: notes)
        let file = referenceFolder(for: id)
        let manager = FileManager.default
        try manager.createDirectory(at: file, withIntermediateDirectories: true)
        do {
            var folder = file
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try folder.setResourceValues(values)
            let text = """
            Product ID: \(id.uuidString)
            Name: \(name)
            Barcode: \(code)
            SKU: \(sku)
            Visual fingerprint: \(fingerprint == nil ? "None" : "vision-v2.bin")
            \(detail)
            """
            if let fingerprint { try fingerprint.write(to: file.appendingPathComponent("vision-v2.bin"), options: .atomic) }
            try Data(text.utf8).write(to: file.appendingPathComponent("product.txt"), options: .atomic)
            try save(existing + [product], movements: snapshot?.movements ?? [],
                     pendingApprovals: snapshot?.pendingApprovals ?? [],
                     approvalHistory: snapshot?.approvalHistory ?? [],
                     approvalPolicy: snapshot?.approvalPolicy ?? InventoryApprovalPolicy())
            return product
        } catch {
            try? manager.removeItem(at: file)
            throw error
        }
    }
}

enum RegistrationError: LocalizedError {
    case missing, duplicate
    var errorDescription: String? {
        switch self {
        case .missing: return "Enter a name and a barcode."
        case .duplicate: return "This code is already assigned. Check Inventory before trying again."
        }
    }
}

extension InventoryStore {
    @MainActor
    func linkPackage(productID: UUID, code: String, size: Int, definition: ProductDefinition? = nil) throws -> InventoryProduct {
        let code = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty, (2...1000).contains(size), var snapshot = try loadSnapshot(),
              let index = snapshot.products.firstIndex(where: { $0.id == productID }) else {
            throw RegistrationError.missing
        }
        guard !snapshot.products.contains(where: { $0.ownsCode(code) }) else {
            throw RegistrationError.duplicate
        }
        let pack = ProductPackage(id: UUID(), barcode: code, size: size, definition: definition)
        var product = snapshot.products[index]
        product.packages = (product.packages ?? []) + [pack]
        snapshot.products[index] = product
        try save(snapshot.products, movements: snapshot.movements, pendingApprovals: snapshot.pendingApprovals,
                 approvalHistory: snapshot.approvalHistory, approvalPolicy: snapshot.approvalPolicy)
        return product
    }
}
