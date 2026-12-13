import Testing
@testable import CollectiveVision

struct LabelIdentityTests {
    @Test func backPanelCannotSupplyAName() {
        let lines = ["SAM DIEGO, CA. 82109 12 FL. OZ.", "5.0% ALC. /VOL. BREWED AND",
                     "BOTTLED BY KARL STRAUGS BREWING COMPANY THE DURGEON", "GENERAL, WOMEN GROULD NOT DRENC"]
        #expect(LabelIdentity.name(front: false, brand: "", product: "KARL STRAUGS", variant: "", size: "", lines: lines).isEmpty)
        #expect(LabelIdentity.name(front: true, brand: "", product: lines[0], variant: "", size: "", lines: lines).isEmpty)
        #expect(LabelIdentity.name(front: true, brand: "", product: "Red Ale", variant: "", size: "", lines: lines).isEmpty)
    }

    @Test func mixedLabelsRequireVisibleNameAndVariant() {
        let lines = ["Acme", "Sparkling Water", "Lemon", "12 fl oz", "Nutrition Facts", "Sodium 5 mg"]
        #expect(LabelIdentity.name(front: true, brand: "Acme", product: "Sparkling Water", variant: "Lemon",
                                   size: "12 fl oz", lines: lines) == "Acme Sparkling Water Lemon 12 fl oz")
        #expect(LabelIdentity.name(front: true, brand: "Acme", product: "Sparkling Water", variant: "Lime",
                                   size: "", lines: lines).isEmpty)
        #expect(LabelIdentity.name(front: true, brand: "Acme", product: "", variant: "", size: "", lines: lines).isEmpty)
    }

    @Test func nonFoodProductsUseSameEvidenceRule() {
        #expect(LabelIdentity.name(front: true, brand: "Valley", product: "Hand Soap", variant: "Citrus",
                                   size: "250 ml", lines: ["VALLEY", "Hand soap", "Citrus", "250 ML"]) == "Valley Hand Soap Citrus 250 ml")
    }
}
