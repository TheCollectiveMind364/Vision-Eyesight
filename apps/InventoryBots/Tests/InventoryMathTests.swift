import Testing
@testable import BotCore

struct InventoryMathTests {
    @Test func coverage() {
        let cases = InventoryProblem.fullSet
        #expect(cases.count == 100)
        #expect(Set(cases.map(\.id)).count == 100)
        #expect(Set(cases.map(\.question)).count == 100)
        #expect(Array(cases.prefix(16)).map(\.id) == InventoryProblem.cases.map(\.id))
        for industry in Industry.allCases {
            let subset = cases.filter { $0.industry == industry }
            #expect(subset.count == 25)
            #expect(subset.filter { $0.expected == "UNKNOWN" }.count == 4)
        }
    }

    @Test(arguments: InventoryProblem.fullSet.map(\.id))
    func score(_ id: String) throws {
        let problem = try #require(InventoryProblem.fullSet.first { $0.id == id })
        let decision = InventorySolver.solve(problem.question)
        #expect(problem.grade(decision.response) == .exact)
        #expect(problem.references.contains { $0.id == problem.topic })
        #expect(decision.explanation != nil)
    }

    @Test func arithmetic() throws {
        for i in 1...100 {
            let result = try InventoryMath.calculate(.pallet(pallets: i, cartons: 8, extra: 3, size: 12, loose: 4))
            #expect(result.value == 96 * i + 40)
            let usable = try InventoryMath.calculate(.available(physical: 400, allocated: i, blocked: i, overlap: i))
            #expect(usable.value == 400 - i)
            let portion = try InventoryMath.calculate(.portions(usable: 31 * i + 30, size: 31))
            #expect(portion.value == i)
        }
    }

    @Test func invalidInputs() {
        let invalid: [InventoryMath.Operation] = [
            .packed(containers: Int.max, size: 100, loose: 1),
            .available(physical: 80, allocated: 3, blocked: 4, overlap: 5),
            .net(gross: 4, containers: 5, tare: 2),
            .display(shelf: 10, endcap: 11, included: true, back: 0),
            .portions(usable: 100, size: 0),
            .exclude(total: 10, excluded: -1),
            .shift(opening: 0, receipts: 1, sales: 2, losses: 0),
            .pallet(pallets: 1, cartons: 0, extra: 0, size: 1, loose: 0)
        ]
        for operation in invalid {
            #expect(throws: InventoryMath.Problem.self) { try InventoryMath.calculate(operation) }
        }
    }

    @Test func unsafeOrIncompleteText() {
        for text in [
            "3 packs of 5 cans and 2 loose bottles. Total?",
            "3 packs of 5 and 2 loose. How many packs?",
            "3 packs of 5 and 2 loose. 2 camera passes. Total?",
            "3 packs of 5 and 2 loose. What is the price?",
            "4 packs of 6 plus 1.5 loose. Total?",
            "4 packs of 6 plus -2 loose. Total?",
            "4 packs of 6 plus 2 loose and 5 damaged. Total?",
            "Sold 2, sold 3, received 5, shift opening 11, wrote off 0. Shift close?",
            "Physical stock 20. 7 allocated and 5 blocked. Available to pick?",
            "Usable yield 250 grams. Portion size 0 grams. Full portions?",
            "1,00 packs of 8 and 3 loose. Total?",
            "Stockroom has 8. Shelf subtotal 35. Endcap with 10. Total?"
        ] {
            #expect(InventorySolver.solve(text).response == "UNKNOWN")
        }
        #expect(InventorySolver.solve("8 six-packs plus 5 individual bottles. Total bottles?").response == "53")
        #expect(InventorySolver.solve("Who can approve a return?") == .unsupported)
    }

    @Test func scopeAndConversions() {
        for phrase in ["for the other store", "belong elsewhere", "counted twice", "same shelf",
                       "voided", "in transit", "returned", "transferred"] {
            #expect(InventorySolver.solve("4 cases of 24 and 9 loose cans, " + phrase + ". Total?").response == "UNKNOWN")
        }
        #expect(InventorySolver.solve("Physical stock 115, 30 allocated, 10 blocked, overlap 4, but the allocation was cancelled. What is available to pick?").response == "UNKNOWN")
        for (question, value, unit) in [
            ("1,000 packs of 8 and 3 loose. Total?", "8003", "units"),
            ("2,400 cases of 12 plus 9 loose cans. How many cans?", "28809", "cans"),
            ("Convert 1.5 lb to oz.", "24", "oz"),
            ("2 US gallons in fl oz", "256", "fl oz"),
            ("1.25 liters to ml", "1250", "mL"),
            ("2 dozen in eggs", "24", "eggs"),
            ("2 packs of 6 plus 3 loose bottles and 4 remaining in an opened pack. How many bottles?", "19", "bottles")
        ] {
            let result = InventorySolver.solve(question)
            #expect(result.response == value)
            #expect(result.unit == unit)
        }
        for question in ["Convert 2 oz to ml", "1 gallon in fl oz", "1.01 lb to oz",
                         "4 cases of 6 plus 3 loose cans, 6 left in an open case. Total?"] {
            #expect(InventorySolver.solve(question).response == "UNKNOWN")
        }
    }
}
