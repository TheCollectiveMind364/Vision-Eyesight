// Switching between simulated and real glasses must never orphan a live camera.

import CoreGraphics
import Testing
@testable import CollectiveVision

@MainActor
@Suite("Camera source switching")
struct AdapterSwitchTests {
    private func mock() -> MockGlassesAdapter {
        let adapter = MockGlassesAdapter()
        adapter.latency = .zero
        return adapter
    }

    @Test func switchesWhileDisconnected() {
        let model = VisionViewModel(adapter: mock())
        let replacement = mock()
        #expect(model.canSwitchAdapter)
        #expect(model.switchAdapter(to: replacement))
        #expect(model.adapter === replacement)
    }

    @Test func refusesToSwitchWhileCameraIsLive() async {
        let original = mock()
        let model = VisionViewModel(adapter: original)
        await model.openEyes()
        await model.startVision()
        #expect(model.isCameraLive)
        #expect(!model.canSwitchAdapter)
        #expect(!model.switchAdapter(to: mock()))
        #expect(model.adapter === original)
        #expect(original.isDeliveringFrames)
    }

    @Test func newAdapterFramesReachThePreview() async {
        let model = VisionViewModel(
            adapter: mock(),
            pipeline: LiveFramePipeline(gate: FramePrivacyGate(detector: NoFaces()))
        )
        let replacement = mock()
        model.switchAdapter(to: replacement)
        await model.openEyes()
        await model.startVision()
        try? await Task.sleep(for: .milliseconds(500))
        #expect(model.latestFrame != nil)
    }

    @Test func simulatorIsNotReportedAsRealGlasses() {
        let model = VisionViewModel(adapter: mock())
        #expect(!model.usesRealGlasses)
    }
}

private struct NoFaces: OnDeviceFaceDetector {
    func detect(_ frame: RawFrame) throws -> [CGRect] { [] }
}
