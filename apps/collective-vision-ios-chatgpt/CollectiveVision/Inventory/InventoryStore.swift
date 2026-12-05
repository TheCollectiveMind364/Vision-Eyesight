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

    private init(fileManagerInternal fileManager: FileManager) {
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
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(InventorySnapshot(products: products, movements: movements, pendingApprovals: pendingApprovals, approvalHistory: approvalHistory, approvalPolicy: approvalPolicy))
        try data.write(to: fileURL, options: .atomic)
    }
}
