import Testing
@testable import CollectiveVision

@Suite("Independent iOS session reducer")
struct VisionSessionStateTests {
    @Test func acceptsOnlyValidLifecycleTransitions() {
        #expect(reduceVisionSession(.disconnected, .connected) == .connected)
        #expect(reduceVisionSession(.connected, .sessionStarted) == .sessionActive)
        #expect(reduceVisionSession(.sessionActive, .previewStarted) == .previewActive)
        #expect(reduceVisionSession(.previewActive, .previewStopped) == .sessionActive)
        #expect(reduceVisionSession(.sessionActive, .sessionEnded) == .connected)
        #expect(reduceVisionSession(.connected, .disconnected) == .disconnected)
    }

    @Test func rejectsOutOfOrderTransitions() {
        #expect(reduceVisionSession(.disconnected, .previewStarted) == .disconnected)
        #expect(reduceVisionSession(.connected, .previewStopped) == .connected)
        #expect(reduceVisionSession(.sessionActive, .disconnected) == .sessionActive)
    }

    @Test func preservesFailureMessage() {
        #expect(reduceVisionSession(.connected, .failed("Device unavailable")) == .failed("Device unavailable"))
    }
}
