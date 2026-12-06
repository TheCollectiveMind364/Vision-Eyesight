import Foundation

/// Persists vendor delivery plans locally; no vendor details or links are uploaded.
struct VendorScheduleStore {
    private let fileURL: URL

    init(fileManager: FileManager = .default) {
        let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.fileURL = directory.appendingPathComponent("collective-vendor-deliveries.json")
    }

    func load() throws -> [VendorDeliverySchedule] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode([VendorDeliverySchedule].self, from: data)
    }

    func save(_ deliveries: [VendorDeliverySchedule]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(deliveries)
        try data.write(to: fileURL, options: .atomic)
    }
}
