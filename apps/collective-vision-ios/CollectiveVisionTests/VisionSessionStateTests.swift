import Testing
@testable import CollectiveVision

@Suite("Session reducer")
struct VisionSessionStateTests {
    @Test func followsTheRequiredOrderForward() {
        var s = VisionSessionState.disconnected
        s = reduceVisionSession(s, .deviceConnected)
        #expect(s == .connected)
        s = reduceVisionSession(s, .sessionStarted)
        #expect(s == .sessionActive)
        s = reduceVisionSession(s, .previewStarted)
        #expect(s == .previewActive)
    }

    @Test func followsTheRequiredOrderBackward() {
        var s = VisionSessionState.previewActive
        s = reduceVisionSession(s, .previewStopped)
        #expect(s == .sessionActive)
        s = reduceVisionSession(s, .sessionEnded)
        #expect(s == .connected)
        s = reduceVisionSession(s, .deviceDisconnected)
        #expect(s == .disconnected)
    }

    @Test func ignoresOutOfOrderEvents() {
        #expect(reduceVisionSession(.disconnected, .previewStarted) == .disconnected)
        #expect(reduceVisionSession(.disconnected, .sessionStarted) == .disconnected)
        #expect(reduceVisionSession(.connected, .previewStarted) == .connected)
        #expect(reduceVisionSession(.previewActive, .deviceDisconnected) == .previewActive)
        #expect(reduceVisionSession(.sessionActive, .deviceDisconnected) == .sessionActive)
    }

    @Test func failureFromAnyState() {
        #expect(reduceVisionSession(.previewActive, .operationFailed(message: "x")) == .failed(message: "x"))
    }
}
