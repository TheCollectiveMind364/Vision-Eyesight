import Foundation

/// JSON-backed local storage. Inventory remains available offline and is not uploaded.
struct InventoryStore {
    private let fileURL: URL

    init(fileManager: FileManager = .default) {
        let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.fileURL = directory.appendingPathComponent("collective-inventory.json")
    }

    func load() throws -> [InventoryProduct]? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode([InventoryProduct].self, from: data)
    }

    func save(_ products: [InventoryProduct]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(products)
        try data.write(to: fileURL, options: .atomic)
    }
}
