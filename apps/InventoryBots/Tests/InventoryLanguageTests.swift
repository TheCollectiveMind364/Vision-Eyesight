import Testing
@testable import BotCore

struct InventoryLanguageTests {
    @Test func independentExamples() {
        let examples = [
            ("7 sealed 13-packs plus 5 loose jars. Total jars?", "96", "jars"),
            ("9 cartons on a pallet, 17 bars per carton. Total bars?", "153", "bars"),
            ("3 cartons. Each carton contains 14 packs. Total packs?", "42", "packs"),
            ("7 sleeves, 3 dozen per sleeve. Total items?", "252", "units"),
            ("Started with 101 jars, restocked 27, sold 43 and scrapped 8. Balance?", "77", "jars"),
            ("Produced 93 bars and sold 93. How many remain?", "0", "bars"),
            ("Started with 87 jars. Sold 62. The final 25 were sold. Remaining?", "0", "jars"),
            ("Opening stock 58. Received 31. Closing balance?", "89", "units"),
            ("Expected 320 jars, observed 212 jars. Percent of expected?", "66.25", "%"),
            ("Counted 0 items. Expected count is 75. % of expected?", "0", "%"),
            ("Convert 56 ounces by weight to pounds.", "3.5", "lb"),
            ("320 US fl oz in US gallons", "2.5", "US gal"),
            ("0.75 US gallons in fluid ounces", "96", "fl oz")
        ]
        for (question, answer, unit) in examples {
            let result = InventorySolver.solve(question)
            #expect(result.response == answer, "\(question): \(String(describing: result.explanation))")
            #expect(result.unit == unit, "\(question)")
        }
    }

    @Test func askForTheMissingFact() {
        for (question, field) in [
            ("Replenish to par. We have 83 jars.", "par level"),
            ("How many full sleeves fit 137 items?", "per sleeve"),
            ("18 cartons in storage. Total items?", "per carton"),
            ("Sales 9. Closing balance?", "opening stock"),
            ("Began with 37, received an unconfirmed amount, sold 7. Balance?", "receipts"),
            ("Expected 90. Percent of expected?", "actual quantity"),
            ("Counted 65. Percent of expected?", "expected quantity"),
            ("Expected 0, counted 33. Percent of expected?", "nonzero"),
            ("Manifest says 130 jars. 7 cartons of 16 jars and 3 loose jars. Total jars?", "total")
        ] {
            let result = InventorySolver.solve(question)
            #expect(result.response == "UNKNOWN", "\(question)")
            #expect(result.explanation?.contains(field) == true, "\(question): \(String(describing: result.explanation))")
        }
    }

    @Test func rejectUnsafeNumbers() {
        for question in [
            "Expected 80 jars. Observed 64 bars. Percent of expected?",
            "Started with 63 bars. Sold 32 and the final 9 were sold. Balance?",
            "19 cases of 7. How many pallets?",
            "23 oz in lb", "9 packs of 17 jars, shipment voided. Total?",
            "7 cartons of 14. How many cartons?", "5 sleeves, 21 per sleeve, some removed. Total?",
            "Began with 25 and sold 7. How many sold?",
            "Opening stock 73. Sold 7, sold 7. Closing balance?",
            "Started with 47 jars. Sold 9 and discarded some. Remaining?",
            "Produced 91 items, sold 12. Sales were canceled. Remaining?",
            "Expected 13 and found 7. Percent of expected?",
            "9 packs of 13 plus 4 loose, some transferred. Total?"
        ] {
            #expect(InventorySolver.solve(question).response == "UNKNOWN", "\(question)")
        }
    }
}
