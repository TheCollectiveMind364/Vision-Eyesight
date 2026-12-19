import Foundation
import SwiftData
import Testing
@testable import BotCore

@MainActor
private func store(_ file: URL? = nil) throws -> MemoryManager {
    let config = file.map { ModelConfiguration(url: $0, cloudKitDatabase: .none) }
        ?? ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    return try MemoryManager(ModelContainer(for: Bot.self, ConversationTurn.self,
                                           MemoryEntry.self, Routine.self, configurations: config))
}

@MainActor private final class Probe: InventoryTool {
    let command: Command
    var calls = 0
    init(_ command: Command) { self.command = command }
    func execute() async throws -> String {
        calls += 1
        return "Synthetic response"
    }
}

@MainActor struct InventoryTests {
    @Test func diskRestart() throws {
        let file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".store")
        try autoreleasepool {
            let memory = try store(file)
            try memory.seed()
            try memory.record("Counter", "You", "Demo")
            try memory.changeRoutine("Counter", trigger: "Hourly", now: .distantPast)
        }
        let reopened = try store(file)
        try reopened.seed()
        try reopened.tick(now: .now, opened: false)
        #expect(try reopened.context.fetchCount(FetchDescriptor<Bot>()) == 3)
        #expect(try reopened.history("Counter").map(\.text) == ["Demo", Sample.demo.report()])
        #expect(try reopened.history("Coordinator").isEmpty)
    }

    @Test(arguments: [Command.calendar, .fetch, .remind, .save])
    func permission(_ command: Command) async throws {
        let memory = try store()
        let probe = Probe(command)
        do {
            try await memory.run(probe, bot: "Counter", approved: false)
            Issue.record("Expected denial")
        } catch BotError.denied {}
        #expect(probe.calls == 0)
        try await memory.run(probe, bot: "Counter", approved: true)
        #expect(probe.calls == 1)
        #expect(try memory.context.fetchCount(FetchDescriptor<MemoryEntry>()) == 3)
    }

    @Test func filesAndBuilder() async throws {
        let memory = try store()
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        for action in [Command.save, .save, .read, .propose] {
            try await memory.run(LocalTool(command: action, folder: folder),
                                 bot: "BotBuilder", approved: action == .save)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).count == 2)
        let turns = try memory.history("BotBuilder")
        #expect(turns[2].text.contains("14 units"))
        #expect(turns[3].text.contains("disabled"))
        #expect(try memory.context.fetchCount(FetchDescriptor<Bot>()) == 0)
    }

    @Test func scheduleAndEvent() throws {
        let memory = try store()
        let start = Date.now
        try memory.changeRoutine("Counter", trigger: "Hourly", now: start)
        try memory.changeRoutine("Counter", trigger: "On open", now: start)
        try memory.tick(now: start, opened: false)
        #expect(try memory.history("Counter").isEmpty)
        try memory.tick(now: start, opened: true)
        let later = start.addingTimeInterval(7200)
        try memory.tick(now: later, opened: false)
        try memory.tick(now: later, opened: false)
        #expect(try memory.history("Counter").count == 2)
        try memory.changeRoutine("Counter", trigger: "Hourly", now: later)
        try memory.tick(now: .distantFuture, opened: false)
        #expect(try memory.history("Counter").count == 2)
    }

    @Test func rejectUnsafeRoutine() throws {
        let memory = try store()
        let unsafe = Routine("Counter", trigger: "Hourly", next: .distantPast)
        unsafe.action = Command.save.rawValue
        unsafe.enabled = true
        memory.context.insert(unsafe)
        try memory.tick(now: .now, opened: true)
        #expect(try memory.history("Counter").isEmpty)
    }

    @Test func bounds() {
        #expect(throws: BotError.self) {
            try Sample(packs: Int.max, size: 6, loose: 2).report()
        }
    }
}

extension InventoryTests {
    @Test func endSessionDropsContextAndLateResponses() async throws {
        let memory = try store()
        try memory.record("Counter", "You", "Prior archive")
        var chat = SessionTranscript<ConversationTurn>()
        let old = chat.generation
        chat.append(ConversationTurn("Counter", "You", "Question"), for: old)
        let output = try await memory.run(Probe(.status), bot: "Counter", approved: true, archive: false)
        chat.append(ConversationTurn("Counter", "Tool", output), for: old)
        #expect(chat.turns.map(\.text) == ["Question", "Synthetic response"])
        chat.reset()
        #expect(chat.turns.isEmpty)
        let fresh = chat.generation
        chat.append(ConversationTurn("Counter", "You", "New question"), for: fresh)
        for role in ["AI draft", "Tool", "Inventory guide"] {
            chat.append(ConversationTurn("Counter", role, "Old answer"), for: old)
        }
        #expect(chat.turns.map(\.text) == ["New question"])
        #expect(try memory.history("Counter").map(\.text) == ["Prior archive"])
    }
}
