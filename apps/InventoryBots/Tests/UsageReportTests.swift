import Foundation
import Testing
@testable import BotCore

struct UsageReportTests {
    private let id = UUID()
    private func fixture(_ plan: UsageInputs?, expected: Int = 14, revision: Int = 1, company: UUID? = nil) -> StockSnapshot {
        StockSnapshot(company:company ?? id,revision:revision,items:[
            StockLine(barcode:"00012",product:"Fictional item",sealed:1,perPack:6,loose:8,
                      expected:expected,minimum:16,planning:plan)])
    }

    @Test func evidenceAndRounding() throws {
        let report = try fixture(.example).usageReport(for:id)
        for phrase in ["Average 3.00 units/day","7 more units","4 full days","Rounded-up units: 15",
                       "Gap 13 units","3 × 6 = 18 units","run out before arrival"] {
            #expect(report.contains(phrase))
        }
        var p = UsageInputs.example
        p.recentWeek = [1,0,0,0,0,0,0]
        p.leadDays = 7
        p.previousWeek = nil
        let fractional = try fixture(p).usageReport(for:id)
        #expect(fractional.contains("7 days · Rounded-up units: 1"))
        #expect(fractional.contains("84 full days"))
        #expect(fractional.contains("Trend unavailable"))
        #expect(fractional.contains("Gap 0 units"))
    }

    @Test func zeroAndUnknownAreDifferent() throws {
        var p = UsageInputs.example
        p.recentWeek = [0,0,0,0,0,0,0]
        let zero = try fixture(p).usageReport(for:id)
        #expect(zero.contains("14 fewer units"))
        #expect(zero.contains("Days of supply unknown"))
        #expect(zero.contains("0 × 6 = 0 units"))
        p.recentWeek?[2] = nil
        let missing = try fixture(p).usageReport(for:id)
        #expect(missing.contains("seven complete days"))
        #expect(!missing.contains("For review"))
        #expect(!missing.contains("Average"))
    }

    @Test func missingInputsAndConflictsBlockOrder() throws {
        for field in [\UsageInputs.usable, \.committedFromUsable, \.confirmedInboundByArrival, \.leadDays, \.orderMultiple] {
            var p = UsageInputs.example
            p[keyPath:field] = nil
            let report = try fixture(p).usageReport(for:id)
            #expect(report.contains("Before estimating"))
            #expect(!report.contains("For review"))
        }
        var p = UsageInputs.example
        p.minimumIsReserve = false
        #expect(try !fixture(p).usageReport(for:id).contains("For review"))
        let discrepancy = try fixture(.example,expected:15).usageReport(for:id)
        #expect(discrepancy.contains("recount"))
        #expect(!discrepancy.contains("full days"))
        #expect(!discrepancy.contains("For review"))
    }

    @Test func demoAndExactMultiples() throws {
        let demo = StockSnapshot.usageExample(company:id)
        let copy = try JSONDecoder().decode(StockSnapshot.self,from:Data(demo.json().utf8))
        #expect(copy == demo)
        #expect(try copy.usageReport(for:id).contains("3 × 6 = 18 units"))
        var p = UsageInputs.example
        p.confirmedInboundByArrival = 7
        #expect(try fixture(p).usageReport(for:id).contains("2 × 6 = 12 units"))
        p.orderMultiple = 0
        let invalid = fixture(p)
        #expect(throws: BotError.self) { try invalid.validate(for:id) }
    }

    @Test func invalidFacts() throws {
        for field in [\UsageInputs.usable, \.committedFromUsable, \.confirmedInboundByArrival, \.leadDays, \.orderMultiple] {
            var p = UsageInputs.example
            p[keyPath:field] = Int.max
            let bad = fixture(p)
            #expect(throws:BotError.self) { try bad.validate(for:id) }
        }
        for week: [Int?] in [[1,2],[-1,0,0,0,0,0,0]] {
            var p = UsageInputs.example
            p.recentWeek = week
            let bad = fixture(p)
            #expect(throws:BotError.self) { try bad.validate(for:id) }
        }
        #expect(throws:BotError.self) { try fixture(.example,revision:2).validate(for:id) }
        #expect(throws:BotError.self) { _ = try fixture(.example).usageReport(for:UUID()) }
    }

    @Test func approvedRevisionAndIsolation() throws {
        let root = URL.temporaryDirectory.appending(path:UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let a = try CompanyDesk.create(root:root,name:"Practice A")
        let b = try CompanyDesk.create(root:root,name:"Practice B")
        #expect(throws:BotError.self) { _ = try a.usageReport() }
        let approved = fixture(.example,company:a.company.id)
        try a.approve(approved)
        try b.approve(fixture(nil,company:b.company.id))
        let result = try a.ask("What should we reorder?")
        #expect(result.answer.contains("18 units"))
        #expect(try a.current() == approved)
        #expect(try b.history().isEmpty)
        #expect(try !b.usageReport().answer.contains("For review"))
        try a.approve(fixture(nil,revision:2,company:a.company.id))
        let new = try a.usageReport()
        #expect(new.revision == 2 && !new.answer.contains("For review"))
    }
}
