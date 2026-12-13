import Foundation
import Testing
@testable import CollectiveVision

@MainActor struct DefinitionTests {
    @Test func lockedIdentityAndSeasonalCodesSurviveReload() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("products.json")
        let store = InventoryStore(fileURL: file)
        let item = try store.register(name: "Lime", code: "01", location: "Shelf", unit: "can",
                                      notes: "Green label", fingerprint: nil, priceCents: 199, lock: true)
        var copy = item
        copy.name = "Other"
        #expect(throws: DefinitionError.self) { try store.save([copy]) }
        copy = item
        copy.barcode = "999"
        #expect(throws: DefinitionError.self) { try store.save([copy]) }
        copy = item
        copy.definition?.locked = false
        #expect(throws: DefinitionError.self) { try store.save([copy]) }
        copy = item
        copy.definition?.looks.append(.init(title: "Winter", text: "Snowflakes", barcode: "02"))
        copy.definition?.priceCents = 249
        try store.save([copy])
        let packDef = ProductDefinition(locked: true, priceCents: 899, unit: "pack", notes: "Green carton")
        var linked = try store.linkPackage(productID: item.id, code: "06", size: 6, definition: packDef)
        linked.packages?[0].definition?.looks.append(.init(title: "Winter", text: "Snow", barcode: "07"))
        try store.save([linked])
        let reopened = try #require(try InventoryStore(fileURL: file).load()?.first)
        #expect(reopened.id == item.id && reopened.quantity == 0)
        #expect(reopened.ownsCode("01") && reopened.ownsCode("02") && reopened.ownsCode("07"))
        #expect(reopened.package(for: "07")?.size == 6 && reopened.package(for: "02") == nil)
        #expect(reopened.package(for: "06")?.definition?.priceCents == 899)
        #expect(reopened.definition?.priceCents == 249 && reopened.definition?.notes == "Green label")
        linked.packages?[0].definition?.notes = "Changed"
        #expect(throws: DefinitionError.self) { try store.save([linked]) }
        #expect(throws: RegistrationError.self) {
            try store.register(name: "Wrong", code: "02", location: "Shelf", unit: "can", notes: "", fingerprint: nil)
        }
    }

    @Test func priceAndLabelDrafts() throws {
        #expect(try ProductDefinition.cents("2.49") == 249)
        #expect(try ProductDefinition.cents("8.9") == 890)
        #expect(try ProductDefinition.cents("") == nil)
        #expect(throws: DefinitionError.self) { try ProductDefinition.cents("-1") }
        #expect(throws: DefinitionError.self) { try ProductDefinition.cents("1.999") }
        #expect(ScanDraft.labelTitle(["NUTRITION FACTS", "Calories 240", "Lime", "LIME", "Cherry", "20 fl oz"]) == "Lime Cherry 20 fl oz")
        #expect(ScanDraft.labelTitle(["012345", "Ingredients", "Total Fat 0g"]) == "")
    }

    @Test func twoLooksOfOneProductAreNotCompetingProducts() {
        let data = [Float(1), Float(0)].withUnsafeBytes { Data($0) }
        let single = VisualReference(name: "Lime", data: data, isBox: false, identity: UUID())
        #expect(VisualReference.match(data, among: [single, single]) == "Lime")
        let other = VisualReference(name: "Cherry", data: data, isBox: false, identity: UUID())
        #expect(VisualReference.match(data, among: [single, other]) == nil)
    }
}
