// Switching between simulated and real glasses must never orphan a live camera.

import CoreGraphics
import Testing
import UIKit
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

    @Test func newAdapterFramesReachThePreview() async throws {
        let original = mock()
        let model = VisionViewModel(
            adapter: original,
            pipeline: LiveFramePipeline(gate: FramePrivacyGate(detector: NoFaces()))
        )
        let replacement = SingleFrameAdapter()
        try #require(model.switchAdapter(to: replacement))
        #expect(original.onFrame == nil)
        await model.openEyes()
        await model.startVision()

        // Use one tiny synthetic frame, not the simulated camera's full-size
        // repeating feed. The real asynchronous privacy pipeline still runs.
        let bytes = Array(repeating: UInt8(255), count: 8 * 8 * 4)
        let image = try #require(FramePixels.image(rgba: bytes, width: 8, height: 8))
        replacement.onFrame?(image)
        for _ in 0..<40 {
            if model.latestFrame != nil { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        let frame = try #require(model.latestFrame)
        #expect(frame.width == 8)
        #expect(frame.height == 8)
    }

    @Test func simulatorIsNotReportedAsRealGlasses() {
        let model = VisionViewModel(adapter: mock())
        #expect(!model.usesRealGlasses)
    }
}

private struct NoFaces: OnDeviceFaceDetector {
    func detect(_ frame: RawFrame) throws -> [CGRect] { [] }
}

/// Manually delivers only the frame supplied by the test.
@MainActor
private final class SingleFrameAdapter: GlassesAdapter {
    let capabilities = GlassesCapabilitySnapshot(availability: [.cameraStream: .available])
    var onFrame: (@MainActor (UIImage) -> Void)?
    var onSessionStabilityChanged: (@MainActor (Bool) -> Void)?

    func connect() async throws {}
    func startSession() async throws {}
    func startPreview() async throws {}
    func stopPreview() async throws {}
    func endSession() async throws {}
    func disconnect() async throws {}
}
