import Foundation
import Testing
@testable import CollectiveVision

@Suite("Offline inventory data")
struct InventoryPersistenceTests {
    @Test func productAndBarcodeSurviveCodableRoundTrip() throws {
        let product = InventoryProduct(
            name: "Sample item",
            sku: "SKU-123",
            location: "Shelf A",
            quantity: 7,
            barcode: "0123456789012"
        )
        let data = try JSONEncoder().encode([product])
        let restored = try JSONDecoder().decode([InventoryProduct].self, from: data)
        #expect(restored == [product])
        #expect(restored.first?.barcode == "0123456789012")
    }
}
