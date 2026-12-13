import Foundation
import Testing
@testable import CollectiveVision

@MainActor struct PackageCountTests {
    let bottle = InventoryProduct(name: "Cola", sku: "COLA", location: "A", quantity: 12, barcode: "001")
    let six = ProductPackage(id: UUID(), barcode: "006", size: 6)
    let single = Detection(key: "sku:cola", name: "Cola", category: "A", lowCount: 2, highCount: 2,
                           confidence: 1, evidence: .visuallyCounted)

    @Test func repeatedAndNestedScansDoNotStack() throws {
        let session = CountSessionViewModel(detector: MockItemDetector())
        session.ingest(single)
        #expect(session.visibleUnitsText == "2")
        let scan = PackageScan(product: bottle, pack: six)
        var counter = LiveShelfCounter()
        let region = NormalizedBoundingBox(x: 0.2, y: 0.2, width: 0.1, height: 0.1)
        for frame in 1...5 {
            let rows = counter.process(frame: frame, objects: [.init(bounds: region, confidence: 1)],
                                       labels: [.init(bounds: region, identity: scan.detection)])
            for row in rows { session.ingest(row) }
        }
        let count = try #require(session.packageCounts["sku:cola"])
        #expect(count.units == 6 && !count.confirmed)
        #expect(session.visibleUnitsText == "0")
        session.confirmPackage(count)
        for _ in 1...5 { session.ingest(single); session.ingest(scan.detection) }
        #expect(session.visibleUnitsText == "6")
        #expect(session.countedItems.isEmpty)
        session.startOver()
        #expect(session.packageCounts.isEmpty && session.visibleUnitsText == "0")
    }

    @Test func sealedOpenedLooseAndOtherProducts() throws {
        let session = CountSessionViewModel(detector: MockItemDetector())
        let scan = PackageScan(product: bottle, pack: six)
        session.ingest(scan.detection)
        var count = try #require(session.packageCounts[scan.productKey])
        count.sealed[six.id] = 3
        count.openedUnits = 4
        count.loose = 2
        session.confirmPackage(count)
        #expect(session.visibleUnitsText == "24")
        session.ingest(Detection(key: "sku:water", name: "Water", category: "B", lowCount: 1, highCount: 1,
                                 confidence: 1, evidence: .visuallyCounted))
        #expect(session.visibleUnitsText == "25")
        count.sealed[six.id] = 0
        session.confirmPackage(count)
        #expect(session.visibleUnitsText == "7")
        let dozen = ProductPackage(id: UUID(), barcode: "012", size: 12)
        session.observePackage(PackageScan(product: bottle, pack: dozen))
        #expect(session.visibleUnitsText == "1")
        let updated = try #require(session.packageCounts[scan.productKey])
        session.confirmPackage(updated)
        #expect(session.visibleUnitsText == "19")
    }

    @Test func persistentLinkRejectsConflictsAndKeepsStock() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("test.json")
        let store = InventoryStore(fileURL: url)
        try store.save([bottle])
        let product = try store.linkPackage(productID: bottle.id, code: "006", size: 6)
        #expect(product.quantity == 12 && product.barcode == "001" && product.ownsCode("006"))
        #expect(try InventoryStore(fileURL: url).load() == [product])
        for code in ["001", "006", "COLA"] {
            #expect(throws: RegistrationError.self) {
                try store.linkPackage(productID: bottle.id, code: code, size: 6)
            }
        }
        #expect(throws: RegistrationError.self) {
            try store.register(name: "Duplicate", code: "006", location: "A", unit: "pack", notes: "", fingerprint: nil)
        }
        #expect(try store.load() == [product])
    }
}
