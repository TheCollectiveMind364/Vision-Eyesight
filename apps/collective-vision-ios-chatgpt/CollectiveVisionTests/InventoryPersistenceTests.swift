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
    @Test func productDescriptionSurvivesCodableRoundTrip() throws {
        let product = InventoryProduct(name: "Sample item", sku: "SKU-456", location: "Shelf B", quantity: 2, barcode: "9876543210123", description: "Blue packaging, keep dry")
        let data = try JSONEncoder().encode(product)
        let restored = try JSONDecoder().decode(InventoryProduct.self, from: data)
        #expect(restored.description == "Blue packaging, keep dry")
        #expect(restored.barcode == "9876543210123")
    }

    @Test func olderProductRecordsCanOmitOptionalFields() throws {
        let id = UUID()
        let json = """
        {
          "id": "\(id.uuidString)",
          "name": "Older item",
          "sku": "OLD-1",
          "location": "Shelf C",
          "quantity": 4
        }
        """.data(using: .utf8)!
        let restored = try JSONDecoder().decode(InventoryProduct.self, from: json)
        #expect(restored.barcode == nil)
        #expect(restored.description == nil)
    }

}
