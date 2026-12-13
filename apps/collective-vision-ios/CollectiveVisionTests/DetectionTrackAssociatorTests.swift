import Testing
@testable import CollectiveVision

struct DetectionTrackAssociatorTests {
    private func box(_ x: Double, category: String = "bottle", confidence: Double = 0.9) -> DetectionTrackAssociator.Box {
        .init(category: category, bounds: .init(x: x, y: 0.1, width: 0.3, height: 0.6), confidence: confidence)
    }

    private func evidence(_ x: Double, key: String = "sku:milk") -> DetectionTrackAssociator.Evidence {
        .init(bounds: .init(x: x, y: 0.3, width: 0.08, height: 0.1), key: key, name: key, confidence: 0.99)
    }

    @Test func allowListAndPersonPolicyStayAsRecorded() {
        #expect(DetectionTrackAssociator.countableCategories == Set(["bottle", "cup", "bowl", "wine glass"]))
        #expect(!DetectionTrackAssociator.countableCategories.contains("person"))
        #expect(DetectionTrackAssociator.admits("person"))
        #expect(!DetectionTrackAssociator.admits("car"))
    }

    @Test func twoBoxesKeepSeparateIdsAfterTheyStabilize() {
        var associator = DetectionTrackAssociator()
        let first = associator.observe(frame: 1, boxes: [box(0.05), box(0.6)], evidence: [])
        #expect(first.count == 2)
        #expect(first.allSatisfy { $0.disposition == .tracking })
        #expect(Set(first.map(\.instanceID)).count == 2)
        let second = associator.observe(frame: 2, boxes: [box(0.05), box(0.6)], evidence: [])
        #expect(Set(second.map(\.instanceID)) == Set(first.map(\.instanceID)))
        #expect(second.allSatisfy { $0.disposition == .stable && $0.consecutiveHits == 2 })
    }

    @Test func repeatedFrameDoesNotAdvanceTracks() {
        var associator = DetectionTrackAssociator()
        _ = associator.observe(frame: 3, boxes: [box(0.05)], evidence: [])
        #expect(associator.observe(frame: 3, boxes: [box(0.05)], evidence: []).isEmpty)
    }

    @Test func lowOverlapStartsANewId() {
        var associator = DetectionTrackAssociator()
        let first = associator.observe(frame: 1, boxes: [box(0.0)], evidence: [])
        let second = associator.observe(frame: 2, boxes: [box(0.7)], evidence: [])
        #expect(second.map(\.instanceID) != first.map(\.instanceID))
    }

    @Test func lowConfidenceDoesNotBecomeStable() {
        var associator = DetectionTrackAssociator()
        _ = associator.observe(frame: 1, boxes: [box(0.1, confidence: 0.4)], evidence: [])
        let next = associator.observe(frame: 2, boxes: [box(0.1, confidence: 0.4)], evidence: [])
        #expect(next.allSatisfy { $0.disposition == .tracking })
    }

    @Test func personIsReviewAndNeverStable() {
        var associator = DetectionTrackAssociator()
        let rows = associator.observe(frame: 1, boxes: [box(0.2, category: "person", confidence: 0.99)], evidence: [evidence(0.25)])
        #expect(rows.count == 1)
        #expect(rows[0].disposition == .personReview)
        #expect(rows[0].evidenceKey == nil)
        let review = rows[0].reviewDetection
        #expect(review?.lowCount == nil && review?.highCount == nil)
        #expect(review?.requiresRecount == true)
        #expect(review?.key.hasPrefix("review:person:") == true)
        let later = associator.observe(frame: 2, boxes: [box(0.2, category: "person")], evidence: [])
        #expect(later[0].disposition == .personReview)
        #expect(later[0].instanceID == rows[0].instanceID)
    }

    @Test func oneLabelInsideOneBoxAttachesThatSku() {
        var associator = DetectionTrackAssociator()
        let rows = associator.observe(frame: 1, boxes: [box(0.1)], evidence: [evidence(0.2)])
        #expect(rows.count == 1)
        #expect(rows[0].evidenceKey == "sku:milk")
        #expect(rows[0].reviewDetection == nil)
    }

    @Test func oneLabelAcrossTwoBoxesAssignsNoSku() {
        var associator = DetectionTrackAssociator()
        let rows = associator.observe(
            frame: 1,
            boxes: [box(0.1), box(0.2)],
            evidence: [evidence(0.22)]
        )
        #expect(rows.count == 2)
        #expect(rows.allSatisfy { $0.evidenceKey == nil && $0.disposition == .ambiguousEvidence })
        #expect(rows.allSatisfy { $0.reviewDetection?.lowCount == nil })
    }

    @Test func labelWithoutABoxDoesNotInventAnInstance() {
        var associator = DetectionTrackAssociator()
        #expect(associator.observe(frame: 1, boxes: [], evidence: [evidence(0.2)]).isEmpty)
    }

    @Test func resetDropsInstanceIds() {
        var associator = DetectionTrackAssociator()
        let before = associator.observe(frame: 1, boxes: [box(0.1)], evidence: [])
        associator.reset()
        let after = associator.observe(frame: 1, boxes: [box(0.1)], evidence: [])
        #expect(before.map(\.instanceID) != after.map(\.instanceID))
    }
}
