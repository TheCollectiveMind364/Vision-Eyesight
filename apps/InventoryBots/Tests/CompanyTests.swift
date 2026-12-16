import Foundation
import Testing
@testable import BotCore

struct CompanyTests {
    private func demo(_ desk: CompanyDesk, _ count: Int, revision: Int = 1) -> StockSnapshot {
        StockSnapshot(company: desk.company.id, revision: revision, items: [
            StockLine(barcode: "00123", product: "Bottle", sealed: 1, perPack: 6,
                      loose: count, expected: 14, minimum: 12)
        ])
    }

    @Test func sameCodeDifferentBusinesses() throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let a = try CompanyDesk.create(root: root, name: "Same name")
        let b = try CompanyDesk.create(root: root, name: "Same name")
        #expect(a.company.id != b.company.id)
        let aPreview = try a.preview(demo(a, 8).json())
        #expect(try a.current() == nil)
        try a.approve(aPreview)
        #expect(throws: BotError.self) { try b.approve(aPreview) }
        #expect(throws: BotError.self) { _ = try b.ask("00123") }
        try b.approve(demo(b, 1))
        #expect(try a.ask("00123").answer.contains("14 units"))
        #expect(try b.history().isEmpty)
        #expect(try b.ask("00123").answer.contains("7 units"))
        #expect(try b.ask("123").answer.contains("No matching"))
        #expect(try a.ask("Low stock").answer.contains("No matching"))
        #expect(try b.ask("Low stock").answer.contains("7 units"))
        #expect(try b.ask("Discrepancies").answer.contains("Difference -7"))
        let reopened = try CompanyDesk(root: root, company: a.company)
        #expect(try reopened.history().count == 2)
        #expect(try reopened.current() == aPreview)
        #expect(try CompanyDesk.list(root: root).count == 2)
    }

    @Test func rejectsInvalidImports() throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let a = try CompanyDesk.create(root: root, name: "Trial")
        let first = demo(a, 0)
        let duplicate = StockSnapshot(company: a.company.id, revision: 1, items: first.items + first.items)
        for invalid in [duplicate, demo(a, -1), demo(a, Int.max), demo(a, 1, revision: 2)] {
            #expect(throws: BotError.self) { try a.approve(invalid) }
        }
        try a.approve(first)
        #expect(throws: BotError.self) { try a.approve(first) }
        #expect(try a.ask("All").revision == 1)
        try a.approve(demo(a, 4, revision: 2))
        #expect(try a.ask("Bottle").answer.contains("10 units"))
        #expect(try a.history().map(\.revision).sorted() == [1, 2])
    }

    @Test func corruptedLatestNeverFallsBack() throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let a = try CompanyDesk.create(root: root, name: "Trial")
        try a.approve(demo(a, 1))
        let file = root.appending(path: a.company.id.uuidString + "/stock-2.json")
        try Data("broken".utf8).write(to: file, options: .withoutOverwriting)
        #expect(throws: (any Error).self) { _ = try a.ask("All") }
        #expect(try a.history().isEmpty)
    }
}

extension CompanyTests {
    @Test func sessionOnlyCompanySwitch() throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let north = try CompanyDesk.create(root: root, name: "Demo")
        let south = try CompanyDesk.create(root: root, name: "Demo")
        try north.approve(demo(north, 8))
        try south.approve(demo(south, 1))
        let archived = try north.ask("00123")
        var chat = SessionTranscript<Exchange>()
        let original = chat.generation
        for company in [north, south, north] {
            let desk = try CompanyDesk(root: root, company: company.company, archiveTurns: false)
            #expect(try desk.history().isEmpty)
            #expect(chat.turns.isEmpty)
            let result = try desk.ask("00123")
            chat.append(result, for: chat.generation)
            #expect(chat.turns.count == 1)
            #expect(result.company == company.company.id)
            #expect(result.answer.contains(company.company == north.company ? "14 units" : "7 units"))
            chat.reset()
            chat.append(archived, for: original)
            #expect(chat.turns.isEmpty)
        }
        #expect(try north.history().map(\.id) == [archived.id])
        #expect(try south.history().isEmpty)
        #expect(try north.current() == demo(north, 8))
        #expect(try south.current() == demo(south, 1))
    }
}
