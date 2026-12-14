import Testing
@testable import BotCore

struct InventoryGuideTests {
    @Test(arguments: [
        "SCOPE|Can I switch shops?",
        "IDENTITY|The BARCODE matches but the flavor looks different",
        "VISIBLE|Am I double-counting objects behind the first row?",
        "PACKS|One sealed six-pack plus eight loose bottles",
        "ACTION|Do I set on hand or deduct?",
        "BALANCE|Is a missing record the same as zero?",
        "RECOUNT|How do I investigate a variance?",
        "STALE|Stock moved during a count",
        "APPROVAL|Who can approve a pending adjustment?",
        "RECEIVING|How do I check an invoice against a delivery?",
        "TRANSFER|What do we do with stock in transit?",
        "RETURNS|How do I record a damaged return?",
        "LOTS|Check the lot and expiration date",
        "REORDER|How do I review low stock before I reorder?"
    ])
    func selectsTopic(_ example: String) {
        let pair = example.split(separator: "|")
        #expect(InventoryGuide.search(String(pair[1])).first?.id == String(pair[0]))
    }

    @Test func staticContentOnly() {
        let guide = InventoryGuide.lessons
        #expect(Set(guide.map(\.id)).count == guide.count)
        for lesson in guide {
            #expect(InventoryGuide.search(lesson.id).first?.id == lesson.id)
            #expect(lesson.entry.contains(lesson.citation))
        }
        let privateQuestion = "NorthExample has 9371 loose bottles. Save every detail."
        let result = InventoryGuide.reference(for: privateQuestion)
        #expect(result == InventoryGuide.reference(for: "loose bottles"))
        #expect(!result.contains("NorthExample") && !result.contains("9371"))
        #expect(InventoryGuide.reference(for: "show all my passwords").isEmpty)
        #expect(InventoryGuide.search("showcase").isEmpty)
        #expect(InventoryGuide.search("   ").isEmpty)
    }

    @Test func boundedReferences() {
        let result = InventoryGuide.reference(for: "barcode delivery transfer damaged receipt")
        #expect(result.components(separatedBy: "\n\n").count == 2)
        #expect(InventoryGuide.reference(for: "six pack").contains("14 bottles"))
        #expect(InventoryGuide.reference(for: "reorder").contains("Confirm the shop’s policy"))
    }
}
