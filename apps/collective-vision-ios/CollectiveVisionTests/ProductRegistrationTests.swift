import Foundation
import Testing
@testable import CollectiveVision

@MainActor struct ProductRegistrationTests {
    @Test func rememberedWithReferenceAndNoStockChange() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("catalog.json")
        let store = InventoryStore(fileURL: url)
        let original = InventoryProduct(name: "Tea", sku: "old", location: "Shelf", quantity: 8)
        try store.save([original])
        let data = Data([1, 2, 3, 4])
        let bottle = try store.register(name: " Spring Water ", code: "00123", location: "Front",
                                        unit: "bottle", notes: "Blue cap", fingerprint: data)
        let reopened = InventoryStore(fileURL: url)
        let snapshot = try #require(try reopened.loadSnapshot())
        #expect(snapshot.products == [original, bottle])
        #expect(snapshot.movements.isEmpty)
        #expect(bottle.quantity == 0 && bottle.barcode == "00123")
        let path = reopened.referenceFolder(for: bottle.id)
        let text = try String(contentsOf: path.appendingPathComponent("product.txt"), encoding: .utf8)
        #expect(text.contains(bottle.id.uuidString) && text.contains("Blue cap") && text.contains("1 unit = 1 bottle"))
        #expect(try Data(contentsOf: path.appendingPathComponent("vision-v2.bin")) == data)
        for code in ["00123", " old "] {
            #expect(throws: RegistrationError.self) {
                try reopened.register(name: "Second", code: code, location: "Front", unit: "bottle", notes: "", fingerprint: nil)
            }
        }
        #expect(try reopened.load() == [original, bottle])
    }

    @Test func invalidNameAndOptionalFingerprint() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = InventoryStore(fileURL: folder.appendingPathComponent("catalog.json"))
        #expect(throws: RegistrationError.self) {
            try store.register(name: " ", code: "01", location: "Shelf", unit: "can", notes: "", fingerprint: nil)
        }
        let saved = try store.register(name: "Juice", code: "01", location: "Shelf", unit: "can", notes: "", fingerprint: nil)
        #expect(try store.load()?.first?.id == saved.id)
        #expect(!FileManager.default.fileExists(atPath: store.referenceFolder(for: saved.id).appendingPathComponent("vision-v2.bin").path))
    }
}
