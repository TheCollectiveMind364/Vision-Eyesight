import Testing
@testable import CollectiveVision

@MainActor
struct CountSessionLifecycleTests {
    @Test func finiteDetectorCompletesSessionAndStopsActiveTimer() async {
        let detector = MockItemDetector()
        detector.interval = .zero
        let session = CountSessionViewModel(detector: detector)

        session.start(at: .freezer, cameraLive: true)
        await session.waitForLoop()

        #expect(session.phase == .finished)
        #expect(session.areaComplete)
        #expect(session.items.count == 7)
        #expect(session.activeDuration(at: .now) >= 0)
        #expect(session.pauseReason == nil)
    }

    @Test func emptyFiniteAreaAlsoCompletesInsteadOfSpinning() async {
        let detector = MockItemDetector()
        detector.interval = .zero
        let session = CountSessionViewModel(detector: detector)

        session.start(at: .wholeStore, cameraLive: true)
        await session.waitForLoop()

        #expect(session.phase == .finished)
        #expect(session.areaComplete)
        #expect(session.items.isEmpty)
    }

    @Test func detectorErrorPausesInsteadOfLeavingFalseLiveState() async {
        let session = CountSessionViewModel(detector: FailingItemDetector())

        session.start(at: .wholeStore, cameraLive: true)
        await session.waitForLoop()

        #expect(session.phase == .paused)
        #expect(session.pauseReason != nil)
        #expect(!session.areaComplete)
    }
}

@MainActor
private final class FailingItemDetector: ItemDetector {
    func reset(for location: StorageLocation) {}
    func nextDetection(in location: StorageLocation) async throws -> Detection? {
        throw TestFailure.recognitionUnavailable
    }
    private enum TestFailure: Error { case recognitionUnavailable }
}
