import XCTest
@testable import CollectiveVision

final class POSAndVendorModelTests: XCTestCase {
    func testVisionTextBoundsConvertBottomLeftToTopLeftCoordinates() {
        let line = RecognizedProductLabelLine(
            text: "Sparkling Water",
            visionBoundingBox: CGRect(x: 0.1, y: 0.2, width: 0.3, height: 0.4)
        )
        XCTAssertEqual(line.text, "Sparkling Water")
        XCTAssertEqual(line.x, 0.1, accuracy: 0.0001)
        XCTAssertEqual(line.y, 0.4, accuracy: 0.0001)
        XCTAssertEqual(line.width, 0.3, accuracy: 0.0001)
        XCTAssertEqual(line.height, 0.4, accuracy: 0.0001)
    }

    func testSquareConnectionStartsDisconnected() {
        let connection = POSConnection()
        XCTAssertEqual(connection.provider, .square)
        XCTAssertEqual(connection.status, .notConnected)
    }

    func testSquareImportMatchesBySKUWithoutMutatingLocalStock() {
        let local = InventoryProduct(name: "Coffee", sku: "COF-1", location: "Shelf A", quantity: 12)
        let variation = SquareCatalogVariation(
            id: "sq-var-1", itemID: "sq-item-1", itemName: "Coffee",
            variationName: "12 oz", sku: "COF-1", barcode: nil,
            locationID: "loc-1", locationName: "Front", description: nil, quantity: 9
        )
        let decision = previewSquareCatalogImport(localProducts: [local], squareVariations: [variation]).first
        XCTAssertEqual(decision?.action, .updateMatched)
        XCTAssertEqual(local.quantity, 12)
    }

    func testSquareImportCreatesUnmatchedItemAsPreviewOnly() {
        let variation = SquareCatalogVariation(
            id: "sq-new", itemID: "sq-item-new", itemName: "New item",
            variationName: nil, sku: "NEW-1", barcode: nil,
            locationID: "loc-1", locationName: "Front", description: nil, quantity: 3
        )
        let decision = previewSquareCatalogImport(localProducts: [], squareVariations: [variation]).first
        XCTAssertEqual(decision?.action, .create)
    }

    func testSquareImportMarksExactMatchUnchanged() {
        let local = InventoryProduct(name: "Coffee", sku: "COF-1", location: "Front", quantity: 9)
        let variation = SquareCatalogVariation(
            id: "sq-var-same", itemID: "sq-item", itemName: "Coffee",
            variationName: nil, sku: "COF-1", barcode: nil,
            locationID: "loc", locationName: "Front", description: nil, quantity: 9
        )
        let decision = previewSquareCatalogImport(localProducts: [local], squareVariations: [variation]).first
        XCTAssertEqual(decision?.action, .unchanged)
    }

    func testVendorScheduleAcceptsHTTPSLinks() throws {
        let schedule = VendorDeliverySchedule(
            vendorName: "Acme Supply",
            deliveryDate: Date(),
            trackingURL: URL(string: "https://vendor.example/track/123")
        )
        XCTAssertNoThrow(try schedule.validate())
    }

    func testVendorScheduleRoundTripsThroughJSONStorageFormat() throws {
        let schedule = VendorDeliverySchedule(
            vendorName: "Acme Supply",
            deliveryDate: Date(timeIntervalSince1970: 1_800_000_000),
            deliveryWindow: "9 AM–12 PM",
            referenceNumber: "PO-100",
            notes: "Loading dock",
            trackingURL: URL(string: "https://vendor.example/track"),
            vendorURL: URL(string: "https://vendor.example")
        )
        let data = try JSONEncoder().encode([schedule])
        let decoded = try JSONDecoder().decode([VendorDeliverySchedule].self, from: data)
        XCTAssertEqual(decoded, [schedule])
    }

    func testVendorScheduleRejectsHTTPLinks() {
        let schedule = VendorDeliverySchedule(
            vendorName: "Acme Supply",
            deliveryDate: Date(),
            trackingURL: URL(string: "http://vendor.example/track")
        )
        XCTAssertThrowsError(try schedule.validate())
    }
}
