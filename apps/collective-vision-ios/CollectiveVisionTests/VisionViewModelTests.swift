// Acceptance checks from apps/collective-vision-android/FIRST_SCREEN_UI_SPEC.md section 8,
// run against the simulated glasses.

import Testing
@testable import CollectiveVision

@MainActor
@Suite("First screen behavior")
struct VisionViewModelTests {
    private func makeModel() -> (VisionViewModel, MockGlassesAdapter) {
        let adapter = MockGlassesAdapter()
        adapter.latency = .zero
        return (VisionViewModel(adapter: adapter), adapter)
    }

    @Test func opensDisconnectedWithCameraOff() {
        let (model, adapter) = makeModel()
        #expect(model.state == .disconnected)
        #expect(!model.isCameraLive)
        #expect(model.cameraText == "Camera inactive — no preview running")
        #expect(model.canOpenEyes)
        #expect(!model.canStartVision && !model.canPauseVision && !model.canCloseEyes)
        #expect(!adapter.isDeliveringFrames)
    }

    @Test func openEyesConnectsButDoesNotStartCamera() async {
        let (model, adapter) = makeModel()
        await model.openEyes()
        #expect(model.state == .connected)
        #expect(!model.isCameraLive)
        #expect(!adapter.isDeliveringFrames)
        #expect(model.canStartVision && model.canCloseEyes && !model.canOpenEyes)
    }

    @Test func startVisionUnavailableUntilConnected() async {
        let (model, adapter) = makeModel()
        await model.startVision()
        #expect(model.state == .disconnected)
        #expect(!adapter.isDeliveringFrames)
    }

    @Test func startVisionRunsLivePreview() async {
        let (model, adapter) = makeModel()
        await model.openEyes()
        await model.startVision()
        #expect(model.state == .previewActive)
        #expect(model.isCameraLive)
        #expect(adapter.isDeliveringFrames)
        #expect(model.canPauseVision && model.canCloseEyes && !model.canStartVision)
        await model.closeEyes()
    }

    @Test func pauseStopsFramesAndKeepsConnection() async {
        let (model, adapter) = makeModel()
        await model.openEyes()
        await model.startVision()
        await model.pauseVision()
        #expect(model.state == .sessionActive)
        #expect(!model.isCameraLive)
        #expect(!adapter.isDeliveringFrames)
        #expect(model.latestFrame == nil)
        #expect(model.canStartVision)
    }

    @Test func closeEyesTearsDownInOrderFromPreview() async {
        let (model, adapter) = makeModel()
        await model.openEyes()
        await model.startVision()
        await model.closeEyes()
        #expect(model.state == .disconnected)
        #expect(!adapter.isDeliveringFrames)
        #expect(model.canOpenEyes)
    }

    @Test func failedConnectStaysDisconnectedWithNotice() async {
        let (model, adapter) = makeModel()
        adapter.failNextConnect = true
        await model.openEyes()
        #expect(model.state == .disconnected)
        #expect(model.notice == "Couldn't connect. Check device availability and try again.")
        #expect(model.canOpenEyes)
    }

    @Test func failedPreviewKeepsTruthfulConnectedState() async {
        let (model, adapter) = makeModel()
        adapter.failNextPreview = true
        await model.openEyes()
        await model.startVision()
        #expect(model.state == .sessionActive)
        #expect(!model.isCameraLive)
        #expect(model.notice == "Camera preview couldn't start. Your device remains connected.")
    }

    @Test func failedTeardownNeverClaimsDisconnected() async {
        let (model, adapter) = makeModel()
        await model.openEyes()
        await model.startVision()
        adapter.failNextTeardown = true
        await model.closeEyes()
        #expect(model.state == .failed(message: "Couldn't safely close the session. Try again."))
        #expect(!adapter.isDeliveringFrames)
        #expect(model.canCloseEyes)

        // Retrying resumes from where teardown stopped.
        await model.closeEyes()
        #expect(model.state == .disconnected)
    }
}
