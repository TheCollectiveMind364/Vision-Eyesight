import Foundation

struct StockLine: Codable, Equatable {
    let barcode: String
    let product: String
    let sealed: Int
    let perPack: Int
    let loose: Int
    let expected: Int
    let minimum: Int
    var planning: UsageInputs? = nil

    func units() throws -> Int {
        guard (1...32).contains(barcode.count),
              barcode.utf8.allSatisfy({ (48...57).contains($0) }),
              validLabel(product), (1...1000).contains(perPack),
              [sealed, loose, expected, minimum].allSatisfy({ (0...1000000).contains($0) })
        else { throw BotError.invalid }
        return sealed * perPack + loose
    }
}

private func validLabel(_ value: String) -> Bool {
    (1...80).contains(value.count) &&
    !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
    value.rangeOfCharacter(from: .controlCharacters) == nil
}

struct StockSnapshot: Codable, Equatable {
    let company: UUID
    let revision: Int
    let items: [StockLine]

    func validate(for id: UUID) throws {
        guard company == id else { throw BotError.denied }
        guard revision > 0, !items.isEmpty, items.count <= 500,
              Set(items.map(\.barcode)).count == items.count else { throw BotError.invalid }
        for item in items {
            let count = try item.units()
            try item.planning?.validate(revision:revision, count:count)
        }
    }

    func json() throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return String(decoding: try encoder.encode(self), as: UTF8.self)
    }
}

struct Company: Codable, Identifiable, Equatable {
    let id: UUID
    let name: String
}

struct Exchange: Codable, Identifiable {
    let id: UUID
    let company: UUID
    let revision: Int
    let date: Date
    let question: String
    let answer: String
}

// One instance binds all reads and writes to one company. No shared message cache.
struct CompanyDesk {
    let company: Company
    private let folder: URL
    private let files = FileManager.default

    private let archiveTurns: Bool

    init(root: URL, company: Company, archiveTurns: Bool = true) throws {
        self.archiveTurns = archiveTurns
        self.company = company
        folder = root.appendingPathComponent(company.id.uuidString)
        let profile = try Data(contentsOf: folder.appendingPathComponent("profile.json"))
        guard try JSONDecoder().decode(Company.self, from: profile) == company else { throw BotError.denied }
    }

    static func create(root: URL, name: String) throws -> CompanyDesk {
        guard validLabel(name) else { throw BotError.invalid }
        let profile = Company(id: UUID(), name: name)
        let directory = root.appendingPathComponent(profile.id.uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(profile).write(to: directory.appendingPathComponent("profile.json"),
                                               options: .withoutOverwriting)
        return try CompanyDesk(root: root, company: profile)
    }

    static func list(root: URL) throws -> [Company] {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return try FileManager.default.contentsOfDirectory(atPath: root.path).compactMap { entry in
            guard let id = UUID(uuidString: entry) else { return nil }
            let file = root.appendingPathComponent(entry).appendingPathComponent("profile.json")
            let profile = try JSONDecoder().decode(Company.self, from: Data(contentsOf: file))
            guard profile.id == id, validLabel(profile.name) else { throw BotError.denied }
            return profile
        }.sorted { $0.name < $1.name }
    }

    private func latest() throws -> Int {
        try files.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix("stock-") }
            .map { filename -> Int in
                guard let n = Int(filename.dropFirst(6).dropLast(5)), n > 0,
                      filename == "stock-\(n).json" else { throw BotError.invalid }
                return n
            }.max() ?? 0
    }

    func current() throws -> StockSnapshot? {
        let n = try latest()
        guard n > 0 else { return nil }
        let file = folder.appendingPathComponent("stock-\(n).json")
        let snapshot = try JSONDecoder().decode(StockSnapshot.self, from: Data(contentsOf: file))
        try snapshot.validate(for: company.id)
        guard snapshot.revision == n else { throw BotError.invalid }
        return snapshot
    }

    func preview(_ text: String) throws -> StockSnapshot {
        guard text.utf8.count <= 512000 else { throw BotError.invalid }
        let result = try JSONDecoder().decode(StockSnapshot.self, from: Data(text.utf8))
        try result.validate(for: company.id)
        let n = try current()?.revision ?? 0
        guard n < Int.max, result.revision == n + 1 else { throw BotError.invalid }
        return result
    }

    func approve(_ snapshot: StockSnapshot) throws {
        let checked = try preview(snapshot.json())
        let file = folder.appendingPathComponent("stock-\(checked.revision).json")
        try JSONEncoder().encode(checked).write(to: file, options: .withoutOverwriting)
    }

    func history() throws -> [Exchange] {
        guard archiveTurns else { return [] }
        return try files.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix("turn-") }
            .map { name in
                let data = try Data(contentsOf: folder.appendingPathComponent(name))
                let turn = try JSONDecoder().decode(Exchange.self, from: data)
                guard turn.company == company.id else { throw BotError.denied }
                return turn
            }.sorted { $0.date < $1.date }
    }

    func managerBrief() throws -> Exchange {
        guard let stock = try current() else { throw BotError.missing }
        return try saveTurn("Manager brief", result: stock.managerBrief(for: company.id), stock: stock)
    }

    func usageReport() throws -> Exchange {
        guard let stock = try current() else { throw BotError.missing }
        return try saveTurn("Usage and replenishment", result: stock.usageReport(for:company.id), stock:stock)
    }

    func ask(_ question: String) throws -> Exchange {
        guard let stock = try current() else { throw BotError.missing }
        let query = question.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty, query.count <= 200 else { throw BotError.invalid }
        // Preserve exact product lookups, even when the name is also a question.
        if ["what should i reorder?", "what should we reorder?", "what should we reorder",
            "how is usage changing?", "how long will our stock last?", "usage and replenishment"].contains(query),
           !stock.items.contains(where: { $0.product.lowercased() == query }) {
            return try saveTurn(question, result: stock.usageReport(for:company.id), stock:stock)
        }
        if ["what needs attention?", "what needs attention", "what should i check first?",
            "what needs my attention?", "give me a manager brief"].contains(query),
           !stock.items.contains(where: { $0.product.lowercased() == query }) {
            return try saveTurn(question, result: stock.managerBrief(for: company.id), stock: stock)
        }
        var lines: [String] = []
        for item in stock.items {
            let units = try item.units()
            switch query {
            case "low stock": guard units < item.minimum else { continue }
            case "discrepancies": guard units != item.expected else { continue }
            case "all": break
            default:
                guard item.barcode == query || item.product.lowercased() == query else { continue }
            }
            let delta = units - item.expected
            lines.append("""
            \(item.product) · \(item.barcode)
            \(item.sealed) × \(item.perPack) + \(item.loose) loose = \(units) units
            Expected \(item.expected) · Difference \(delta) · Minimum \(item.minimum)
            """)
        }
        let result = lines.isEmpty ? "No matching records in this snapshot." : lines.joined(separator: "\n\n")
        return try saveTurn(question, result: result, stock: stock)
    }

    private func saveTurn(_ question: String, result: String, stock: StockSnapshot) throws -> Exchange {
        let turn = Exchange(id: UUID(), company: company.id, revision: stock.revision,
                            date: .now, question: question, answer: result)
        guard archiveTurns else { return turn }
        try JSONEncoder().encode(turn).write(to: folder.appendingPathComponent("turn-\(turn.id).json"),
                                            options: .withoutOverwriting)
        return turn
    }
}
