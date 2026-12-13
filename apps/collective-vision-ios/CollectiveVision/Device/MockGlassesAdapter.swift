// Simulated glasses for building and testing without hardware.
// Produces a moving test pattern instead of a real camera feed.

import UIKit

@MainActor
final class MockGlassesAdapter: GlassesAdapter {
    /// The mock only advertises the camera stream it actually simulates.
    /// It must not imply that audio, display, or physical capture are available.
    let capabilities = GlassesCapabilitySnapshot(
        availability: [.cameraStream: .available]
    )

    var onFrame: (@MainActor (UIImage) -> Void)?
    var onSessionStabilityChanged: (@MainActor (Bool) -> Void)?

    /// Set before an action to make the next call fail, for testing error states.
    var failNextConnect = false
    var failNextPreview = false
    var failNextTeardown = false
    /// Fails stopPreview() before frames stop, like hardware that won't let go.
    var failNextStopPreview = false

    /// Simulated hardware latency. Tests set this to zero.
    var latency: Duration = .milliseconds(600)

    private var frameTask: Task<Void, Never>?
    private(set) var isDeliveringFrames = false

    func connect() async throws {
        try await pause()
        if failNextConnect { failNextConnect = false; throw GlassesAdapterError.deviceUnavailable }
    }

    func startSession() async throws {
        try await pause()
    }

    func startPreview() async throws {
        try await pause()
        if failNextPreview { failNextPreview = false; throw GlassesAdapterError.previewFailed }
        isDeliveringFrames = true
        frameTask = Task { [weak self] in
            var tick = 0
            while !Task.isCancelled {
                guard let self else { return }
                // Raw ingress only. VisionViewModel.attach submits this image to FramePrivacyGate.
                self.onFrame?(MockGlassesAdapter.testPattern(tick: tick))
                tick += 1
                try? await Task.sleep(for: .milliseconds(66))
            }
        }
    }

    func stopPreview() async throws {
        if failNextStopPreview { failNextStopPreview = false; throw GlassesAdapterError.teardownFailed }
        frameTask?.cancel()
        frameTask = nil
        isDeliveringFrames = false
        try await pause()
    }

    func endSession() async throws {
        try await pause()
        if failNextTeardown { failNextTeardown = false; throw GlassesAdapterError.teardownFailed }
    }

    func disconnect() async throws {
        try await pause()
    }

    private func pause() async throws {
        if latency > .zero { try await Task.sleep(for: latency) }
    }

    /// A simple moving bar pattern labeled as simulated, so nobody mistakes it for a real feed.
    static func testPattern(tick: Int) -> UIImage {
        let size = CGSize(width: 360, height: 640)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let colors: [UIColor] = [.systemGray, .systemGray2, .systemGray3, .systemGray4, .systemGray5]
            let barWidth = size.width / CGFloat(colors.count)
            let offset = CGFloat(tick * 4).truncatingRemainder(dividingBy: size.width)
            for (index, color) in colors.enumerated() {
                color.setFill()
                var x = CGFloat(index) * barWidth + offset
                if x >= size.width { x -= size.width }
                ctx.fill(CGRect(x: x, y: 0, width: barWidth, height: size.height))
                ctx.fill(CGRect(x: x - size.width, y: 0, width: barWidth, height: size.height))
            }
            let label = "SIMULATED GLASSES\nframe \(tick)" as NSString
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            label.draw(
                in: CGRect(x: 0, y: size.height / 2 - 30, width: size.width, height: 60),
                withAttributes: [
                    .font: UIFont.monospacedSystemFont(ofSize: 18, weight: .semibold),
                    .foregroundColor: UIColor.black,
                    .paragraphStyle: style,
                ]
            )
        }
    }
}
