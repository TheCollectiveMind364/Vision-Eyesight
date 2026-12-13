import Foundation
import Testing
@testable import CollectiveVision

@Suite("Offline inventory data")
struct InventoryPersistenceTests {
    @MainActor
    @Test func newInventoryStartsEmpty() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let model = InventoryScreenModel(store: InventoryStore(fileURL: url))
        #expect(model.products.isEmpty)
    }

    @MainActor
    @Test func unknownBarcodeDoesNotCreateAProduct() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("inventory.json")
        let model = InventoryScreenModel(store: InventoryStore(fileURL: url))
        model.acceptScannedBarcode("0123456789012")

        #expect(model.products.isEmpty)
        #expect(model.selectedProductID == nil)
        #expect(model.searchText == "0123456789012")
        #expect(model.movements.isEmpty)
        #expect(model.errorMessage?.contains("verified business") == true)
    }

    @MainActor
    @Test func barcodeAndOcrIdentificationDoNotChangeQuantity() throws {
        let tenant = UUID(uuidString: "11111111-1111-4111-8111-111111111111")!
        let user = UUID(uuidString: "33333333-3333-4333-8333-333333333333")!
        let product = InventoryProduct(name: "Test Soda", sku: "SODA-1", location: "Aisle", quantity: 4, barcode: "111")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("inventory.json")
        let model = InventoryScreenModel(store: InventoryStore(fileURL: url), initialProducts: [product])
        let context = TenantContext(userId: user, tenantId: tenant, role: .staff)
        let json = """
        {"products":[{"id":"\(product.id.uuidString)","name":"Test Soda","sku":"SODA-1","barcode":"111","location":"Aisle","quantity":4}]}
        """.data(using: .utf8)!
        let bytes = MemoryTenantInventoryBytes(files: [BusinessCatalogPath.inventoryFile(tenantId: tenant): json])
        model.identificationCatalog = FileTenantBoundCatalog(bytes: bytes)

        model.acceptScannedBarcode("111", symbology: "ean13", context: context)
        #expect(model.identification?.status == .matched)
        #expect(model.products.first?.quantity == 4)
        #expect(model.movements.isEmpty)
        #expect(model.selectedProductID == product.id)

        let lines = [IdentificationTextLine(text: "Test Soda", x: 0.1, y: 0.2, width: 0.4, height: 0.1)]
        let ocr = ProductIdentification.identify(
            catalog: model.identificationCatalog, context: context, barcode: nil, labelLines: lines, ocrFailed: false
        )
        model.presentIdentification(ocr, context: context)
        #expect(ocr.status == .ambiguous)
        #expect(model.pickIdentificationCandidate(product.id.uuidString.lowercased()))
        #expect(model.identification?.status == .ambiguous)
        #expect(model.products.first?.quantity == 4)
        #expect(model.movements.isEmpty)

        model.rejectIdentification()
        #expect(model.products.first?.quantity == 4)
        #expect(model.selectedProductID == nil)
    }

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


    @Test func pendingApprovalsHistoryAndThresholdsSurviveStoreRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("inventory.json")
        let store = InventoryStore(fileURL: url)
        let product = InventoryProduct(name: "Soap", sku: "SOAP-1", location: "A", quantity: 20)
        let change = InventoryChange(productID: product.id, operation: .setOnHand,
                                     enteredQuantity: 5, previousQuantity: 20, newQuantity: 5)
        let pending = PendingInventoryApproval(id: UUID(), change: change,
            reason: "Official count", submittedBy: "staff-1", submittedAt: Date(timeIntervalSince1970: 100))
        let record = InventoryApprovalRecord(id: UUID(), requestID: pending.id,
            productID: product.id, submittedBy: "staff-1", decidedBy: "manager-1",
            method: .offlinePIN, approved: true, decisionReason: "Verified",
            previousQuantity: 20, requestedQuantity: 5, decidedAt: Date(timeIntervalSince1970: 200))
        let policy = InventoryApprovalPolicy(absoluteThreshold: 7, percentThreshold: 15)
        try store.save([product], movements: [], pendingApprovals: [pending],
                       approvalHistory: [record], approvalPolicy: policy)
        guard let saved = try store.loadSnapshot() else { Issue.record("Expected saved inventory snapshot."); return }
        #expect(saved.pendingApprovals == [pending])
        #expect(saved.approvalHistory == [record])
        #expect(saved.approvalPolicy == policy)
    }

}
