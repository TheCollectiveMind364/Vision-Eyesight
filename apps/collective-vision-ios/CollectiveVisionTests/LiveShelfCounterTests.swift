import Testing
@testable import CollectiveVision

struct LiveShelfCounterTests {
    private func object(_ x: Double, confidence: Double = 0.85) -> LiveShelfCounter.Object {
        .init(bounds: .init(x: x, y: 0.1, width: 0.3, height: 0.7), confidence: confidence)
    }
    private func label(_ x: Double, key: String = "sku:milk", confidence: Double = 0.99) -> LiveShelfCounter.Label {
        .init(bounds: .init(x: x, y: 0.4, width: 0.08, height: 0.1),
              identity: .init(key: key, name: key, category: "Dairy", lowCount: nil,
                              highCount: nil, confidence: confidence, evidence: .labelRecognized))
    }

    @Test func oneFrameCannotConfirmAndTwoPackagesCountOnceEach() {
        var counter = LiveShelfCounter()
        let objects = [object(0.1), object(0.6)]
        let labels = [label(0.2), label(0.7)]
        #expect(counter.process(frame: 1, objects: objects, labels: labels).first?.lowCount == nil)
        #expect(counter.process(frame: 1, objects: objects, labels: labels).isEmpty)
        for frame in 2...8 {
            let rows = counter.process(frame: frame, objects: objects, labels: labels)
            #expect(rows.count == 1)
            #expect(rows.first?.lowCount == 2)
        }
    }

    @Test func uncertainEvidenceNeverCounts() {
        for (objects, labels) in [
            ([], [label(0.2)]), ([object(0.1)], [label(0.7)]),
            ([object(0.1), object(0.15)], [label(0.2)]),
            ([object(0.1)], [label(0.2), label(0.3, key: "sku:juice")]),
            ([object(0.1)], [label(0.2, key: "barcode:123")]),
            ([object(0.1, confidence: 0.4)], [label(0.2)]),
            ([object(0.1)], [label(0.2, confidence: 0.4)])
        ] {
            var counter = LiveShelfCounter()
            for frame in 1...4 {
                let rows = counter.process(frame: frame, objects: objects, labels: labels)
                #expect(!rows.isEmpty && rows.allSatisfy { $0.lowCount == nil })
            }
        }
    }

    @MainActor @Test func sessionPromotesLabelAndFlagsLostTrack() {
        let session = CountSessionViewModel(detector: MockItemDetector())
        var counter = LiveShelfCounter()
        for frame in 1...11 {
            let visible = frame <= 2 || frame >= 7
            let rows = counter.process(frame: frame, objects: visible ? [object(0.1)] : [],
                                       labels: visible ? [label(0.2)] : [])
            for row in rows { session.ingest(row) }
            if frame == 2 {
                session.ingest(label(0.2).identity)
                #expect(session.visibleUnitsText == "1")
            }
            if frame >= 7 {
                #expect(session.countedItems.isEmpty)
                #expect(session.identifiedItems.count == 1)
            }
        }
    }

    @Test func independentProductsAndSessionReset() {
        var counter = LiveShelfCounter()
        let objects = [object(0.1), object(0.6)]
        let labels = [label(0.2), label(0.7, key: "sku:juice")]
        _ = counter.process(frame: 5, objects: objects, labels: labels)
        #expect(counter.process(frame: 4, objects: objects, labels: labels).isEmpty)
        let rows = counter.process(frame: 6, objects: objects, labels: labels)
        #expect(rows.map(\.key) == ["sku:juice", "sku:milk"])
        #expect(rows.compactMap(\.lowCount) == [1, 1])
        let labelOnly = counter.process(frame: 7, objects: [], labels: labels)
        #expect(labelOnly.map(\.confidence) == [0.85, 0.85])
        counter = LiveShelfCounter()
        #expect(counter.process(frame: 1, objects: objects, labels: labels).allSatisfy { $0.lowCount == nil })
    }
}
