import Testing
@testable import BotCore

/// The calculator must not show a number when the question contains words it
/// cannot bind. Synthetic wording only; none of it comes from a blind set.
struct UnverifiedWordsTests {
    @Test(arguments: [
        "Opening stock 60, sold 14, donated 5 of them. Closing balance?",
        "Opening stock 60, received 18. We sent that delivery back. Closing balance?",
        "Opening stock 60, received 18 but the receipt was undone. Closing balance?",
        "5 cases of 12 plus 7 loose jars. The cases are the supplier's. How many jars do we own?",
        "5 cases of 12 plus 7 loose jars; the cases are owned by a distributor. How many jars are ours?",
        "5 cases of 12 plus 7 loose jars at the east store. How many jars at the west store?",
        "5 cases of 12 plus 7 loose jars but none of it is ours. How many jars do we own?",
        "We don't have 5 cases of 12 plus 7 loose jars anymore. How many jars?",
        "5 cases of 12 plus 7 loose jars were here last week. How many jars now?",
        "3 packs of 8 bars plus 2 loose bars. All of it is held. How many bars?",
        "3 packs of 8 bars plus 2 loose bars that were rejected. How many bars?",
        "5 cases of 12 plus 7 loose jars. The cases are empty. How many jars?",
        "5 cases of 12 plus 7 loose jars. The cases were issued. How many jars?",
        "5 cases of 12 plus 7 loose jars. The same cases were counted. How many jars?",
        "5 cases of 12 plus 7 loose jars, the loose jars are in the cases. How many jars?",
    ])
    func refusesUnverifiedWording(_ question: String) {
        let decision = InventorySolver.solve(question)
        #expect(decision.response == "UNKNOWN" || decision.response == nil, "\(question) → \(String(describing: decision.response))")
    }

    @Test func plainQuestionsStillCompute() {
        for (question, answer) in [
            ("5 cases of 12 plus 7 loose jars. How many jars?", "67"),
            ("Shift opening 60, received 18, sold 14, wrote off 3. What is the shift close?", "61"),
            ("5 cases of 12 plus 7 loose spools. How many spools?", "67"),
            ("3 packs of 8 bars plus 2 loose bars, no other changes. How many bars?", "26"),
        ] {
            #expect(InventorySolver.solve(question).response == answer, "\(question)")
        }
    }

    @Test func refusalNamesTheWordsAndIsAWordingMiss() {
        let decision = InventorySolver.solve("5 cases of 12 plus 7 loose jars at the east store. How many jars?")
        guard case .clarify(let kind, let reason) = decision else {
            Issue.record("expected a clarification, got \(String(describing: decision.response))")
            return
        }
        #expect(kind == .parseMiss)
        #expect(reason.contains("east"))
    }

    @Test func scopeWordsNeedTheirBindingConstruction() {
        #expect(InventorySolver.unverifiedWords("Of 40 units, 6 are on consignment. What is our store-owned count?").isEmpty)
        #expect(InventorySolver.unverifiedWords("40 units, 6 are consigned. How many units?").contains("consigned"))
    }
}
