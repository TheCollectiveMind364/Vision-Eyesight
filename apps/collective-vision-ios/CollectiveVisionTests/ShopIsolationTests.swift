import Foundation
import Testing
@testable import CollectiveVision

@MainActor struct ShopIsolationTests {
    @Test func sameBarcodeIndependentCatalogsAndReferences() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let id = UUID()
        let scopes: [ShopScope] = [.practice, .local(id), .business(id), .local(UUID()), .business(UUID())]
        #expect(Set(scopes.map(\.managerAccount)).count == scopes.count)
        #expect(Set(scopes.map(\.accessAccount)).isDisjoint(with: scopes.map(\.managerAccount)))
        var ids: [UUID] = []
        for (index, scope) in scopes.enumerated() {
            let store = scope.inventory(root: root)
            #expect(try store.load() == nil)
            let product = try store.register(name: "Shop \(index)", code: "001", location: "A",
                                             unit: "bottle", notes: "Label \(index)", fingerprint: Data([UInt8(index)]),
                                             priceCents: 100 + index, lock: true)
            ids.append(product.id)
            var updated = try store.linkPackage(productID: product.id, code: "002", size: index + 2)
            updated.quantity = index * 10
            var policy = InventoryApprovalPolicy()
            policy.absoluteThreshold = index + 1
            let pending = PendingInventoryApproval(id: UUID(), change: .init(productID: product.id,
                operation: .receive, enteredQuantity: 1, previousQuantity: updated.quantity, newQuantity: updated.quantity + 1),
                reason: "Request \(index)", submittedBy: "Worker", submittedAt: Date())
            try store.save([updated], movements: [], pendingApprovals: [pending], approvalPolicy: policy)
            let schedule = VendorScheduleStore(directory: scope.directory(root: root))
            #expect(try schedule.load().isEmpty)
            try schedule.save([VendorDeliverySchedule(vendorName: "Vendor \(index)", deliveryDate: Date())])
        }
        for (index, scope) in scopes.enumerated() {
            let store = scope.inventory(root: root)
            let data = try #require(try store.loadSnapshot())
            #expect(data.products.count == 1 && data.products.first?.id == ids[index])
            #expect(data.products.first?.quantity == index * 10)
            #expect(data.products.first?.definition?.priceCents == 100 + index)
            #expect(data.products.first?.package(for: "002")?.size == index + 2)
            #expect(data.pendingApprovals.map(\.reason) == ["Request \(index)"])
            #expect(data.approvalPolicy.absoluteThreshold == index + 1)
            let deliveries = try VendorScheduleStore(directory: scope.directory(root: root)).load()
            #expect(deliveries.map(\.vendorName) == ["Vendor \(index)"])
            for (other, productID) in ids.enumerated() {
                let file = store.referenceFolder(for: productID).appendingPathComponent("vision-v2.bin")
                #expect(FileManager.default.fileExists(atPath: file.path) == (index == other))
            }
        }
    }

    @Test func badShopFileNeverFallsBackToPractice() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let legacy = ShopScope.practice.inventory(root: root)
        try legacy.save([InventoryProduct(name: "Practice", sku: "001", location: "Test", quantity: 10)])
        let area = ShopScope.local(UUID())
        let dir = area.directory(root: root)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("malformed".utf8).write(to: dir.appendingPathComponent("collective-inventory.json"))
        #expect(throws: (any Error).self) { try area.inventory(root: root).load() }
        #expect(try legacy.load()?.first?.name == "Practice")
    }
}
