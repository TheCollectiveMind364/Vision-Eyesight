import XCTest
@testable import CollectiveVision

final class POSAndVendorModelTests: XCTestCase {
    func testSquareConnectionStartsDisconnected() {
        let connection = POSConnection()
        XCTAssertEqual(connection.provider, .square)
        XCTAssertEqual(connection.status, .notConnected)
    }

    func testVendorScheduleAcceptsHTTPSLinks() throws {
        let schedule = VendorDeliverySchedule(
            vendorName: "Acme Supply",
            deliveryDate: Date(),
            trackingURL: URL(string: "https://vendor.example/track/123")
        )
        XCTAssertNoThrow(try schedule.validate())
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
