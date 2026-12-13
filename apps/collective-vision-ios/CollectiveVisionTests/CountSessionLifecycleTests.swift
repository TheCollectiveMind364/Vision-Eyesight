import Foundation
import Testing
@testable import CollectiveVision

@MainActor
struct CountSessionLifecycleTests {
    @Test func finiteDetectorCompletesSessionAndStopsActiveTimer() async {
        let detector = MockItemDetector()
        detector.interval = .zero
        let session = CountSessionViewModel(detector: detector)

        session.start(at: StorageLocation.utahParlor[0], cameraLive: true)
        await session.waitForLoop()

        #expect(session.phase == .finished)
        #expect(session.areaComplete)
        #expect(session.items.count == 7)
        #expect(session.activeDuration(at: Date()) >= 0)
        #expect(session.pauseReason == nil)
    }

    @Test func emptyFiniteAreaAlsoCompletesInsteadOfSpinning() async {
        let detector = MockItemDetector()
        detector.interval = .zero
        let session = CountSessionViewModel(detector: detector)

        session.start(at: StorageLocation.wholeStore, cameraLive: true)
        await session.waitForLoop()

        #expect(session.phase == .finished)
        #expect(session.areaComplete)
        #expect(session.items.isEmpty)
    }

    @Test func detectorErrorPausesInsteadOfLeavingFalseLiveState() async {
        let session = CountSessionViewModel(detector: FailingItemDetector())

        session.start(at: StorageLocation.wholeStore, cameraLive: true)
        await session.waitForLoop()

        #expect(session.phase == .paused)
        #expect(session.pauseReason != nil)
        #expect(!session.areaComplete)
    }

    @Test func manualFinishIsClearlyIncompleteAndStopsTimer() async {
        var clock = Date(timeIntervalSince1970: 1_000)
        let detector = MockItemDetector()
        detector.interval = .seconds(60)
        let session = CountSessionViewModel(detector: detector, now: { clock })

        session.start(at: StorageLocation.utahParlor[0], cameraLive: true)
        clock = Date(timeIntervalSince1970: 1_012)
        session.finish()

        #expect(session.phase == .finished)
        #expect(!session.areaComplete)
        #expect(session.activeDuration(at: Date(timeIntervalSince1970: 2_000)) == 12)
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
