import Foundation
import Testing
@testable import BotCore

struct ManagerBriefTests {
    private func line(_ code: String, _ units: Int, _ minimum: Int, _ expected: Int,
                      _ name: String = "Demo") -> StockLine {
        StockLine(barcode:code,product:name,sealed:units/6,perPack:6,loose:units%6,
                  expected:expected,minimum:minimum)
    }

    @Test func sortedOnce() throws {
        let id = UUID()
        let stock = StockSnapshot(company:id,revision:4,items:[
            line("001",13,12,10),line("003",0,3,5),line("002",7,9,7),line("004",6,6,6)])
        let brief = try stock.managerBrief(for:id)
        #expect(brief.contains("snapshot 4 · 3 of 4"))
        #expect(brief.components(separatedBy:"Demo · 003").count == 2)
        #expect(!brief.contains("Demo · 004"))
        let order = brief.split(separator:"\n").filter { $0.hasPrefix("Demo ·") }.map(String.init)
        #expect(order == ["Demo · 003","Demo · 002","Demo · 001"])
        #expect(brief.contains("1 × 6 + 1 loose = 7 units"))
        #expect(brief.contains("2 below minimum of 9"))
        #expect(brief.contains("3 above expected 10"))
        #expect(brief.contains("5 below expected 5"))
        #expect(throws: BotError.self) { _ = try stock.managerBrief(for:UUID()) }
    }

    @Test func zeroIsNotAlwaysAStockout() throws {
        let id = UUID()
        let clear = StockSnapshot(company:id,revision:1,items:[line("01",0,0,0),line("02",7,7,7)])
        #expect(try clear.managerBrief(for:id).contains("0 of 2 products flagged"))
        let difference = StockSnapshot(company:id,revision:2,items:[line("01",0,0,12)])
        let report = try difference.managerBrief(for:id)
        #expect(!report.contains("Out of stock"))
        #expect(report.contains("12 below expected 12"))
    }

    @Test func usesApprovedRevisionOnly() throws {
        let root = URL.temporaryDirectory.appending(path:UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let a = try CompanyDesk.create(root:root,name:"A")
        let b = try CompanyDesk.create(root:root,name:"B")
        #expect(throws: BotError.self) { _ = try a.managerBrief() }
        try a.approve(StockSnapshot(company:a.company.id,revision:1,items:[line("005",4,8,10,"North")]))
        try b.approve(StockSnapshot(company:b.company.id,revision:1,items:[line("005",8,8,8,"South")]))
        let next = StockSnapshot(company:a.company.id,revision:2,items:[line("005",9,8,9,"North")])
        _ = try a.preview(next.json())
        let first = try a.ask("What needs attention?")
        #expect(first.revision == 1 && first.answer.contains("North"))
        #expect(try a.current()?.revision == 1)
        #expect(try b.history().isEmpty)
        let other = try b.managerBrief()
        #expect(!other.answer.contains("North"))
        #expect(other.answer.contains("0 of 1"))
        try a.approve(next)
        let latest = try a.ask("What should I check first?")
        #expect(latest.revision == 2 && latest.answer.contains("0 of 1"))
        #expect(try a.history().count == 2)
        #expect(try a.current() == next)
    }

    @Test func exactProductWins() throws {
        let root = URL.temporaryDirectory.appending(path:UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let desk = try CompanyDesk.create(root:root,name:"Practice")
        try desk.approve(StockSnapshot(company:desk.company.id,revision:1,
            items:[line("01",10,10,10,"What needs attention?"),line("02",0,9,8)]))
        #expect(try desk.ask("What needs attention?").answer.contains("10 units"))
        #expect(try desk.managerBrief().answer.contains("Demo · 02"))
    }
}
