import Foundation
import Testing
@testable import CollectiveVision

struct SessionInstanceLedgerTests {
    private func stable(_ id: UUID, key: String? = "sku:milk", name: String = "Milk") -> DetectionTrackAssociator.Track {
        .init(instanceID: id, category: "bottle", bounds: .init(x: 0.1, y: 0.1, width: 0.3, height: 0.6),
              confidence: 0.9, consecutiveHits: 2, evidenceKey: key, evidenceName: name, disposition: .stable)
    }

    @Test func oneInstanceCountsOnceAndASecondInstanceAddsOne() {
        var ledger = SessionInstanceLedger()
        let first = UUID()
        let second = UUID()
        let once = ledger.note([stable(first)])
        #expect(once.first?.lowCount == 1)
        let again = ledger.note([stable(first)])
        #expect(again.first?.lowCount == 1)
        #expect(ledger.totals["sku:milk"] == 1)
        let two = ledger.note([stable(first), stable(second)])
        #expect(two.map(\.lowCount) == [1, 2])
        #expect(ledger.totals["sku:milk"] == 2)
    }

    @Test func unlabeledStableTrackIsReviewAndNotCounted() {
        var ledger = SessionInstanceLedger()
        let rows = ledger.note([stable(UUID(), key: nil, name: "Milk")])
        #expect(rows.first?.lowCount == nil)
        #expect(rows.first?.requiresRecount == true)
        #expect(ledger.totals.isEmpty)
    }

    @Test func resetClearsSessionTotals() {
        var ledger = SessionInstanceLedger()
        _ = ledger.note([stable(UUID())])
        ledger.reset()
        #expect(ledger.totals.isEmpty)
        #expect(ledger.note([stable(UUID())]).first?.lowCount == 1)
    }

    @Test func blankNameDoesNotConfirm() {
        #expect(SessionCountConfirmation.confirm(named: "  ", totals: ["sku:milk": 1]) == nil)
    }

    @MainActor @Test func namedConfirmationDoesNotChangeInventory() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("catalog.json")
        let store = InventoryStore(fileURL: url)
        try store.save([InventoryProduct(name: "Milk", sku: "milk", location: "Shelf", quantity: 4)])
        let before = try Data(contentsOf: url)

        let session = CountSessionViewModel(detector: MockItemDetector())
        session.start(at: .wholeStore, cameraLive: true)
        session.finish()
        #expect(session.confirmSession(named: " ") == nil)
        let confirmation = try #require(session.confirmSession(named: "Ada"))
        #expect(confirmation.confirmerName == "Ada")
        #expect(confirmation.writesOfficialInventory == false)
        #expect(confirmation.totals.isEmpty)

        #expect(try Data(contentsOf: url) == before)
        let snapshot = try #require(try store.loadSnapshot())
        #expect(snapshot.movements.isEmpty)
        #expect(snapshot.products.first?.quantity == 4)
    }
}
