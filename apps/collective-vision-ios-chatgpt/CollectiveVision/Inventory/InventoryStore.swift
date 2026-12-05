import Foundation

private struct InventorySnapshot: Codable {
    var products: [InventoryProduct]
    var movements: [InventoryMovement]
}

/// Local JSON storage with compatibility for the original product-array format.
struct InventoryStore {
    private let fileURL: URL

    init(fileManager: FileManager = .default) {
        let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.fileURL = directory.appendingPathComponent("collective-inventory.json")
    }

    func load() throws -> [InventoryProduct]? {
        try loadSnapshot()?.products
    }

    func loadSnapshot() throws -> (products: [InventoryProduct], movements: [InventoryMovement])? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let snapshot = try? decoder.decode(InventorySnapshot.self, from: data) {
            return (snapshot.products, snapshot.movements)
        }
        let legacyProducts = try decoder.decode([InventoryProduct].self, from: data)
        return (legacyProducts, [])
    }

    func save(_ products: [InventoryProduct]) throws {
        try save(products, movements: [])
    }

    func save(_ products: [InventoryProduct], movements: [InventoryMovement]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(InventorySnapshot(products: products, movements: movements))
        try data.write(to: fileURL, options: .atomic)
    }
}
