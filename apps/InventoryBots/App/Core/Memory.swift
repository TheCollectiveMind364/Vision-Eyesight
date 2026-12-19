import Foundation
import SwiftData

@Model final class Bot {
    var name: String
    var purpose: String
    var prompt: String

    init(_ name: String, _ purpose: String) {
        self.name = name
        self.purpose = purpose
        prompt = """
        You are \(name). \(purpose) Discuss fictional inventory only.
        Never invent counts, claim actions, ask for secrets or identify people.
        No access to official records. Suggest verification for uncertain quantities.
        """
    }
}

@Model final class ConversationTurn {
    var bot: String
    var role: String
    var text: String
    var time: Date

    init(_ bot: String, _ role: String, _ text: String) {
        self.bot = bot
        self.role = role
        self.text = text
        time = .now
    }
}

@Model final class MemoryEntry {
    var bot: String
    var event: String
    var time: Date

    init(_ bot: String, _ event: String) {
        self.bot = bot
        self.event = event
        time = .now
    }
}

@Model final class Routine {
    var bot: String
    var trigger: String
    var action: String
    var next: Date
    var enabled = false

    init(_ bot: String, trigger: String, next: Date) {
        self.bot = bot
        self.trigger = trigger
        self.next = next
        action = Command.status.rawValue
    }
}

enum Command: String, CaseIterable, Sendable {
    case status = "Count sample"
    case save = "Save sample report"
    case read = "Read saved report"
    case calendar = "Count inventory events today"
    case fetch = "Fetch public sample"
    case remind = "Remind me in one minute"
    case propose = "Draft a count bot"

    var needsConsent: Bool {
        switch self {
        case .status, .read, .propose: false
        default: true
        }
    }

    var detail: String {
        switch self {
        case .calendar: "Read today’s calendar locally and return only the number of titles starting with [Inventory]. The system may ask for full calendar access."
        case .fetch: "Contact raw.githubusercontent.com for the public demo file. No conversation data is sent."
        case .remind: "Schedule one local reminder on this device."
        case .save: "Append a new fictional count report to this app’s local files."
        default: rawValue
        }
    }
}

struct Sample: Codable, Equatable {
    let packs: Int
    let size: Int
    let loose: Int

    static let demo = Sample(packs: 1, size: 6, loose: 8)
    func report() throws -> String {
        guard (0...10000).contains(packs), (1...1000).contains(size),
              (0...10000).contains(loose) else { throw BotError.invalid }
        return "Demo · \(packs) packs × \(size) + \(loose) loose = \(packs * size + loose) units."
    }
}

enum BotError: Error { case invalid, denied, missing }

@MainActor protocol InventoryTool {
    var command: Command { get }
    func execute() async throws -> String
}

@MainActor struct LocalTool: InventoryTool {
    let command: Command
    let folder: URL

    func execute() async throws -> String {
        switch command {
        case .status: return try Sample.demo.report()
        case .save:
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let file = folder.appendingPathComponent(UUID().uuidString + ".json")
            try JSONEncoder().encode(Sample.demo).write(to: file, options: .withoutOverwriting)
            return "Saved a new sample report."
        case .read:
            let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .creationDateKey, .fileSizeKey]
            let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys))
            let reports = try files.compactMap { file -> (URL, Date)? in
                guard file.pathExtension == "json", UUID(uuidString: file.deletingPathExtension().lastPathComponent) != nil else { return nil }
                let info = try file.resourceValues(forKeys: keys)
                guard info.isRegularFile == true, info.isSymbolicLink == false,
                      (info.fileSize ?? Int.max) < 1024 else { return nil }
                return (file, info.creationDate ?? .distantPast)
            }
            guard let file = reports.max(by: { $0.1 < $1.1 })?.0 else { throw BotError.missing }
            return try JSONDecoder().decode(Sample.self, from: Data(contentsOf: file)).report()
        case .propose:
            return """
            Review only · CountHelper
            Allowed action: Count sample
            Hourly routine: disabled
            Swift proposal: Bot("CountHelper", "Explain the sample count. Never write stock.")
            """
        default: throw BotError.invalid
        }
    }
}

@MainActor final class MemoryManager {
    private let container: ModelContainer
    let context: ModelContext

    init(_ container: ModelContainer) {
        self.container = container
        context = container.mainContext
        context.autosaveEnabled = false
    }

    func save() throws {
        do { try context.save() }
        catch { context.rollback(); throw error }
    }

    func seed() throws {
        let existing = try context.fetch(FetchDescriptor<Bot>()).map(\.name)
        for (name, purpose) in [
            ("Coordinator", "Help route inventory questions."),
            ("Counter", "Explain loose and packed units."),
            ("BotBuilder", "Propose review-only inventory bot templates.")
        ] where !existing.contains(name) {
            context.insert(Bot(name, purpose))
        }
        try save()
    }

    func record(_ bot: String, _ role: String, _ text: String) throws {
        context.insert(ConversationTurn(bot, role, text))
        try save()
    }

    func history(_ bot: String) throws -> [ConversationTurn] {
        var query = FetchDescriptor<ConversationTurn>(
            predicate: #Predicate { $0.bot == bot },
            sortBy: [SortDescriptor(\.time, order: .reverse)])
        query.fetchLimit = 8
        return Array(try context.fetch(query).reversed())
    }

    @discardableResult
    func run(_ tool: any InventoryTool, bot: String, approved: Bool,
             archive: Bool = true) async throws -> String {
        let name = tool.command.rawValue
        let allowed = approved || !tool.command.needsConsent
        context.insert(MemoryEntry(bot, "\(name) · " + (allowed ? "allowed" : "denied")))
        try save()
        guard allowed else { throw BotError.denied }
        let output: String
        do { output = try await tool.execute() }
        catch {
            context.insert(MemoryEntry(bot, "\(name) · failed"))
            try save()
            throw error
        }
        context.insert(MemoryEntry(bot, "\(name) · completed"))
        if archive { try record(bot, "Tool", output) } else { try save() }
        return output
    }

    func changeRoutine(_ bot: String, trigger: String, now: Date) throws {
        guard ["Hourly", "On open"].contains(trigger) else { throw BotError.invalid }
        let routines = try context.fetch(FetchDescriptor<Routine>())
        let existing = routines.first { $0.bot == bot && $0.trigger == trigger }
        let routine = existing ?? Routine(bot, trigger: trigger, next: now)
        if existing == nil { context.insert(routine) }
        routine.enabled.toggle()
        routine.next = trigger == "Hourly" ? now.addingTimeInterval(3600) : now
        context.insert(MemoryEntry(bot, "\(trigger) · enabled \(routine.enabled)"))
        try save()
    }

    func tick(now: Date, opened: Bool) throws {
        for routine in try context.fetch(FetchDescriptor<Routine>()) where routine.enabled {
            guard routine.action == Command.status.rawValue, routine.next <= now,
                  routine.trigger == "Hourly" || (opened && routine.trigger == "On open") else { continue }
            routine.next = now.addingTimeInterval(routine.trigger == "Hourly" ? 3600 : 1)
            context.insert(ConversationTurn(routine.bot, "Routine", try Sample.demo.report()))
            context.insert(MemoryEntry(routine.bot, "\(routine.trigger) · sample completed"))
        }
        try save()
    }
}

// One lifetime for both the visible conversation and model context.
// Never hydrate this buffer from the persistent practice archive.
struct SessionTranscript<T> {
    private(set) var generation = UUID()
    private(set) var turns: [T] = []
    private(set) var started = Date.now

    mutating func reset() { self = Self() }

    mutating func append(_ turn: T, for token: UUID) {
        guard token == generation else { return }
        turns.append(turn)
    }
}
