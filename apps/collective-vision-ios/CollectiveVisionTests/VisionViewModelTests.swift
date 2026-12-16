// Acceptance checks from apps/collective-vision-android/FIRST_SCREEN_UI_SPEC.md section 8,
// run against the simulated glasses.

import Testing
import UIKit
@testable import CollectiveVision

@MainActor
@Suite("First screen behavior")
struct VisionViewModelTests {
    private func makeModel() -> (VisionViewModel, MockGlassesAdapter) {
        let adapter = MockGlassesAdapter()
        adapter.latency = .zero
        return (VisionViewModel(adapter: adapter), adapter)
    }


    @Test func faceProcessorWithholdsAnImageWithoutDecodedPixels() {
        let processor = FacePrivacyProcessor()
        #expect(processor.process(UIImage()) == nil)
    }

    @Test func faceProcessorAcceptsAValidFrameWhenNoFacesAreDetected() {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 48, height: 48))
        let image = renderer.image { context in
            context.cgContext.setFillColor(UIColor.gray.cgColor)
            context.cgContext.fill(CGRect(x: 0, y: 0, width: 48, height: 48))
        }
        let processed = FacePrivacyProcessor().process(image)
        #expect(processed != nil)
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

    // Codex review finding: a failure at stopPreview() must not report the camera off.
    @Test func failedStopPreviewNeverClaimsCameraOff() async {
        let (model, adapter) = makeModel()
        await model.openEyes()
        await model.startVision()
        adapter.failNextStopPreview = true
        await model.closeEyes()

        #expect(adapter.isDeliveringFrames) // the mock really is still running
        #expect(model.cameraStatus == .unconfirmed)
        #expect(model.cameraNeedsIndicator)
        #expect(model.cameraText == "Camera may still be on — shutdown not confirmed")
        #expect(model.cameraText != "Camera inactive — no preview running")
        #expect(model.canCloseEyes)

        // Retrying stops the preview first, then finishes teardown.
        await model.closeEyes()
        #expect(model.state == .disconnected)
        #expect(model.cameraStatus == .inactive)
        #expect(!adapter.isDeliveringFrames)
    }

    // Codex review finding: the app-wide indicator follows camera status, not the tab.
    @Test func indicatorTracksLiveAndClearsAfterClose() async {
        let (model, _) = makeModel()
        #expect(!model.cameraNeedsIndicator)
        await model.openEyes()
        #expect(!model.cameraNeedsIndicator)
        await model.startVision()
        #expect(model.cameraNeedsIndicator)
        await model.pauseVision()
        #expect(!model.cameraNeedsIndicator)
        await model.startVision()
        await model.closeEyes()
        #expect(!model.cameraNeedsIndicator)
    }
}
