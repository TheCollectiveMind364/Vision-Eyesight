import Testing
@testable import BotCore

struct CurriculumTests {
    @Test func coverage() {
        let problems = InventoryProblem.cases
        #expect(Set(problems.map(\.id)).count == 16)
        #expect(Set(problems.map(\.topic)) == Set(Industry.allCases.flatMap(\.lessons).map(\.id)))
        for industry in Industry.allCases {
            let cases = problems.filter { $0.industry == industry }
            #expect(cases.count == 4)
            #expect(cases.filter { $0.expected == "UNKNOWN" }.count == 1)
        }
    }

    @Test(arguments: InventoryProblem.cases.map(\.id))
    func retrieval(_ id: String) throws {
        let p = try #require(InventoryProblem.cases.first { $0.id == id })
        #expect(p.references.contains { $0.id == p.topic })
        #expect(p.prompt.count < 350)
        #expect(!p.prompt.contains(p.reason))
        #expect(!InventoryGuide.reference(for: p.prompt).contains(p.reason))
        #expect(p.grade(p.expected) == .exact)
        #expect(p.grade(nil) == .unavailable)
        #expect(p.grade("Maybe " + p.expected) == .review)
    }

    @Test func strictScoring() {
        let p = InventoryProblem.cases[0]
        #expect(p.grade("23.") == .exact)
        #expect(p.grade("123") == .review)
        #expect(p.grade("23 or 46") == .review)
        #expect(p.grade("UNKNOWN") == .review)
        #expect(p.grade(" ") == .unavailable)
        #expect(InventoryProblem.cases[3].grade("unknown") == .exact)
        #expect(InventoryProblem.cases[3].grade("0") == .review)
    }
}
