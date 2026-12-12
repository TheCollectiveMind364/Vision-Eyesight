import Foundation
import Testing
@testable import CollectiveVision

@Suite("Physical instance tracking")
struct PhysicalInstanceTrackerTests {
    private func box(_ x: Double, _ y: Double, _ width: Double = 0.2, _ height: Double = 0.2) -> NormalizedBoundingBox {
        .init(x: x, y: y, width: width, height: height)
    }
    private func observation(_ key: String = "sku-a", _ x: Double) -> ProductObjectObservation {
        .init(productKey: key, bounds: box(x, 0.2), confidence: 0.95)
    }

    @Test func repeatedFramesCountOnePhysicalObjectOnce() {
        var tracker = PhysicalInstanceTracker()
        #expect(tracker.observe([observation("sku-a", 0.1)]).isEmpty)
        let first = tracker.observe([observation("sku-a", 0.11)])
        #expect(first.count == 1)
        #expect(first[0].kind == .counted)
        for _ in 0..<10 { #expect(tracker.observe([observation("sku-a", 0.1)]).isEmpty) }
    }

    @Test func twoSameSkuObjectsReceiveSeparateCounts() {
        var tracker = PhysicalInstanceTracker()
        let pair = [observation("sku-a", 0.05), observation("sku-a", 0.65)]
        #expect(tracker.observe(pair).isEmpty)
        let events = tracker.observe(pair)
        #expect(events.count == 2)
        #expect(events.allSatisfy { $0.kind == .counted })
        #expect(Set(events.map(\.instanceID)).count == 2)
    }

    @Test func differentProductsAreTrackedSeparately() {
        var tracker = PhysicalInstanceTracker()
        let frame = [observation("sku-a", 0.05), observation("sku-b", 0.65)]
        _ = tracker.observe(frame)
        let events = tracker.observe(frame)
        #expect(Set(events.map(\.productKey)) == Set(["sku-a", "sku-b"]))
    }

    @Test func reappearanceAfterTrackLossRequiresManualReview() {
        var tracker = PhysicalInstanceTracker(maximumMissedFrames: 1)
        _ = tracker.observe([observation("sku-a", 0.1)])
        let counted = tracker.observe([observation("sku-a", 0.1)])
        #expect(counted.count == 1)
        _ = tracker.observe([])
        _ = tracker.observe([])
        let review = tracker.observe([observation("sku-a", 0.1)])
        #expect(review.count == 1)
        #expect(review[0].kind == .manualReview)
        #expect(tracker.observe([observation("sku-a", 0.1)]).isEmpty)
    }

    @Test func invalidGeometryAndConfidenceAreRejected() {
        var tracker = PhysicalInstanceTracker()
        let invalid = [
            ProductObjectObservation(productKey: "sku-a", bounds: box(-0.1, 0.2), confidence: 0.9),
            ProductObjectObservation(productKey: "sku-a", bounds: box(0.1, 0.2, 0, 0.2), confidence: 0.9),
            ProductObjectObservation(productKey: "sku-a", bounds: box(0.9, 0.2, 0.2, 0.2), confidence: 0.9),
            ProductObjectObservation(productKey: "sku-a", bounds: box(0.1, 0.2), confidence: .nan),
            ProductObjectObservation(productKey: "sku-a", bounds: box(0.1, 0.2), confidence: 1.1),
            ProductObjectObservation(productKey: "  ", bounds: box(0.1, 0.2), confidence: 0.9),
        ]
        for item in invalid {
            #expect(tracker.observe([item]).isEmpty)
            #expect(tracker.observe([item]).isEmpty)
        }
        #expect(tracker.frameNumber == invalid.count * 2)
    }

    @Test func lowConfidenceObjectDoesNotConfirmCount() {
        var tracker = PhysicalInstanceTracker()
        let low = ProductObjectObservation(productKey: "sku-a", bounds: box(0.1, 0.2), confidence: 0.3)
        _ = tracker.observe([low])
        #expect(tracker.observe([low]).isEmpty)
    }
}
