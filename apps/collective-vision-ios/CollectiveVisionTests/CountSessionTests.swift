import Foundation
import Testing
@testable import CollectiveVision

@MainActor
private final class ContinuousTestDetector: ItemDetector {
    let continuesUntilStopped = true
    private(set) var calls = 0

    func reset(for location: StorageLocation) { calls = 0 }

    func nextDetection(in location: StorageLocation) async throws -> Detection? {
        calls += 1
        try await Task.sleep(for: .milliseconds(10))
        guard calls > 1 else { return nil }
        return Detection(key: "seen", name: "Seen item", category: "Test", lowCount: nil,
                         highCount: nil, confidence: 0.9, evidence: .labelRecognized)
    }
}

@MainActor
@Suite("Live count session")
struct CountSessionTests {
    private let freezer = StorageLocation.utahParlor[0]

    private func makeSession() -> (CountSessionViewModel, MockItemDetector) {
        let detector = MockItemDetector()
        detector.interval = .zero
        return (CountSessionViewModel(detector: detector), detector)
    }

    private func detection(_ key: String, low: Int?, high: Int?, confidence: Double,
                           evidence: Evidence = .visuallyCounted) -> Detection {
        Detection(key: key, name: key, category: "Test", lowCount: low, highCount: high,
                  confidence: confidence, evidence: evidence)
    }

    @Test func refusesToStartWithCameraOff() {
        let (session, _) = makeSession()
        session.start(at: freezer, cameraLive: false)
        #expect(session.phase == .choosingLocation)
        #expect(session.pauseReason == "Start the camera first.")
    }

    @Test func buildsTheListLiveFromTheWalkthrough() async {
        let (session, _) = makeSession()
        session.start(at: freezer, cameraLive: true)
        #expect(session.phase == .running)
        await session.waitForLoop()

        let script = MockItemDetector.script(for: .freezer)
        #expect(session.observations == script.count)
        #expect(session.areaComplete)
        // Repeat sightings refine items instead of duplicating them.
        #expect(session.items.count == Set(script.map(\.key)).count)
        #expect(session.phase == .finished) // finite sources finish when their script is exhausted
    }

    @Test func continuousDetectorKeepsScanningAfterAnEmptyFrame() async {
        let detector = ContinuousTestDetector()
        let session = CountSessionViewModel(detector: detector)
        session.start(at: freezer, cameraLive: true)
        // Wait for the second scan rather than a fixed 35 ms, so the test holds
        // when other tests (e.g. on-device OCR) are loading the CPU.
        let deadline = Date().addingTimeInterval(2)
        while session.observations == 0 && Date() < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
        session.pause()
        #expect(detector.calls > 1)
        #expect(session.observations > 0)
        #expect(!session.areaComplete)
    }

    @Test func mockDetectorDoesNotScriptNewLiveStoreLocations() {
        #expect(MockItemDetector.script(for: .aisle).isEmpty)
        #expect(MockItemDetector.script(for: .dairy).isEmpty)
        #expect(MockItemDetector.script(for: .wholeStore).isEmpty)
    }

    @Test func recognizedLabelDoesNotInventAUnitCount() {
        let (session, _) = makeSession()
        session.ingest(detection("milk", low: nil, high: nil, confidence: 0.98, evidence: .labelRecognized))
        #expect(session.items.count == 1)
        #expect(session.items[0].name == "milk")
        #expect(session.items[0].countText == "Count needed")
        #expect(session.visibleUnitsText == "0")
    }

    @Test func secondLookWithBetterConfidenceRefinesTheCount() {
        let (session, _) = makeSession()
        session.ingest(detection("choc", low: 2, high: 3, confidence: 0.68, evidence: .partiallyObscured))
        session.ingest(detection("choc", low: 3, high: 3, confidence: 0.86))
        #expect(session.items.count == 1)
        let item = session.items[0]
        #expect(item.countText == "3")
        #expect(item.evidence == .visuallyCounted)
        #expect(item.timesSeen == 2)
    }

    @Test func worseLookDoesNotOverwriteABetterEstimate() {
        let (session, _) = makeSession()
        session.ingest(detection("vanilla", low: 4, high: 4, confidence: 0.91))
        session.ingest(detection("vanilla", low: 1, high: 2, confidence: 0.40, evidence: .partiallyObscured))
        #expect(session.items[0].countText == "4")
        #expect(session.items[0].timesSeen == 2)
    }

    @Test func hiddenStockIsUnknownNotGuessed() {
        let (session, _) = makeSession()
        session.ingest(detection("vanilla", low: 4, high: 4, confidence: 0.91))
        session.ingest(detection("back-stack", low: nil, high: nil, confidence: 0.3, evidence: .notObservable))
        #expect(session.countedItems.map(\.id) == ["vanilla"])
        #expect(session.unknownItems.map(\.id) == ["back-stack"])
        #expect(session.unknownItems[0].countText == "Unknown")
        #expect(session.visibleUnitsText == "4")
    }

    @Test func rangesAddUpAsRanges() {
        let (session, _) = makeSession()
        session.ingest(detection("a", low: 4, high: 4, confidence: 0.9))
        session.ingest(detection("b", low: 2, high: 3, confidence: 0.7))
        #expect(session.visibleUnitsText == "6–7")
    }

    @Test func cameraStoppingPausesTheCount() {
        let (session, _) = makeSession()
        session.start(at: freezer, cameraLive: true)
        session.cameraStopped()
        #expect(session.phase == .paused)
        #expect(session.pauseReason == "Camera stopped, so the count paused. Nothing was lost.")

        // Can't resume blind.
        session.resume(cameraLive: false)
        #expect(session.phase == .paused)
        session.resume(cameraLive: true)
        #expect(session.phase == .running)
    }

    @Test func pausedSessionTakesNoNewObservations() async {
        let (session, detector) = makeSession()
        detector.interval = .milliseconds(50)
        session.start(at: freezer, cameraLive: true)
        session.pause()
        try? await Task.sleep(for: .milliseconds(200))
        #expect(session.observations == 0)
    }

    @Test func finishThenStartOverClearsTheEstimate() async {
        let (session, _) = makeSession()
        session.start(at: freezer, cameraLive: true)
        await session.waitForLoop()
        session.finish()
        #expect(session.phase == .finished)
        #expect(!session.items.isEmpty)
        session.startOver()
        #expect(session.phase == .choosingLocation)
        #expect(session.items.isEmpty)
    }
}
