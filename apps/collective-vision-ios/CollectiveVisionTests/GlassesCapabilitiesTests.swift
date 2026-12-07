import XCTest
@testable import CollectiveVision

final class GlassesCapabilitiesTests: XCTestCase {
    func testUnknownCapabilitiesFailClosed() {
        let snapshot = GlassesCapabilitySnapshot.unknown
        XCTAssertFalse(snapshot.supports(.displayOutput))
        XCTAssertEqual(snapshot.state(for: .displayOutput), .unknown)
    }

    func testCapabilityCanBeUpdatedIndependently() {
        var snapshot = GlassesCapabilitySnapshot.unknown
        snapshot.set(.available, for: .cameraStream)
        snapshot.set(.permissionRequired, for: .microphoneInput)
        snapshot.set(.unavailable, for: .displayOutput)

        XCTAssertTrue(snapshot.supports(.cameraStream))
        XCTAssertFalse(snapshot.supports(.microphoneInput))
        XCTAssertEqual(snapshot.state(for: .microphoneInput), .permissionRequired)
        XCTAssertEqual(snapshot.state(for: .displayOutput), .unavailable)
        XCTAssertEqual(snapshot.state(for: .photoCapture), .unknown)
    }

    @MainActor
    func testMockAdvertisesOnlyWhatItActuallySimulates() {
        let adapter = MockGlassesAdapter()
        let capabilities = adapter.capabilities

        XCTAssertTrue(capabilities.supports(.cameraStream))
        XCTAssertFalse(capabilities.supports(.displayOutput))
        XCTAssertFalse(capabilities.supports(.microphoneInput))
        XCTAssertEqual(capabilities.state(for: .photoCapture), .unknown)
    }
}