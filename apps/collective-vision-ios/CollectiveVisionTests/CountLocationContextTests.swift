import Foundation
import Testing
@testable import CollectiveVision

@Suite("Count location context")
struct CountLocationContextTests {
    @Test func accurateFixProducesOnlyCoarseAreaKey() {
        let context = CountLocationContextFactory.fromFix(
            latitude: 32.7157, longitude: -117.1611,
            accuracyMeters: 20, capturedAt: Date(timeIntervalSince1970: 1_000))
        #expect(context.isUsable)
        #expect(context.areaKey?.hasPrefix("cell:") == true)
        #expect(context.areaKey?.contains("32.7157") == false)
    }

    @Test func inaccurateOrMissingFixFallsBackToCameraOnly() {
        let inaccurate = CountLocationContextFactory.fromFix(
            latitude: 32.7, longitude: -117.1,
            accuracyMeters: 100, capturedAt: .now)
        let missing = CountLocationContextFactory.fromFix(
            latitude: nil, longitude: nil,
            accuracyMeters: nil, capturedAt: .now)
        #expect(!inaccurate.isUsable)
        #expect(!missing.isUsable)
    }

    @Test func invalidCoordinatesAreRejected() {
        let latitude = CountLocationContextFactory.fromFix(
            latitude: 91, longitude: 0, accuracyMeters: 5, capturedAt: .now)
        let longitude = CountLocationContextFactory.fromFix(
            latitude: 0, longitude: 181, accuracyMeters: 5, capturedAt: .now)
        #expect(!latitude.isUsable)
        #expect(!longitude.isUsable)
    }

    @Test func nearbyFixesShareCoarseCell() {
        let first = CountLocationContextFactory.fromFix(
            latitude: 32.71571, longitude: -117.16111,
            accuracyMeters: 15, capturedAt: .now)
        let second = CountLocationContextFactory.fromFix(
            latitude: 32.71575, longitude: -117.16115,
            accuracyMeters: 18, capturedAt: .now)
        #expect(first.areaKey == second.areaKey)
    }
}
