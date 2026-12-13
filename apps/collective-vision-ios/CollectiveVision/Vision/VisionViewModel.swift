// Drives the first screen: Open Eyes, Start Vision, Pause Vision, Close Eyes.
// Behavior follows apps/collective-vision-android/FIRST_SCREEN_UI_SPEC.md.
// The screen state only changes after the adapter confirms each step.

import SwiftUI

@MainActor
@Observable
final class VisionViewModel {
    enum Activity: Equatable {
        case idle, connecting, starting, pausing, closing

        var progressText: String? {
            switch self {
            case .idle: return nil
            case .connecting: return "Opening eyes…"
            case .starting: return "Starting vision…"
            case .pausing: return "Pausing vision…"
            case .closing: return "Closing session…"
            }
        }
    }

    private(set) var state: VisionSessionState = .disconnected
    private(set) var activity: Activity = .idle
    /// A non-blocking notice, e.g. a failed connect. The state above stays truthful.
    private(set) var notice: String?
    /// Increments only when FramePrivacyGate publishes a frame. A withheld frame does not advance it.
    private(set) var frameSequence = 0
    /// Published only after FramePrivacyGate. Nil means the preview shows nothing.
    private(set) var latestFrame: ReleasedFrame?
    private(set) var previewHoldText: String?

    /// Where teardown stopped if Close Eyes failed partway, so a retry resumes safely.
    private var cleanupFrom: VisionSessionState?
    private var transitionHold = 0
    private var sessionStable = true
    private var lastLayoutSize: CGSize = .zero
    private var layoutToken = 0

    private(set) var adapter: GlassesAdapter
    private let pipeline: LiveFramePipeline

    init(adapter: GlassesAdapter, pipeline: LiveFramePipeline = LiveFramePipeline(gate: FramePrivacyGate())) {
        self.adapter = adapter
        self.pipeline = pipeline
        attach(adapter)
    }

    /// Clears the preview while the scene size, orientation, or capture session is changing.
    func beginUnmappedTransition() {
        transitionHold += 1
        latestFrame = nil
        previewHoldText = FaceBlurBudget.withheldText
    }

    func endUnmappedTransition() {
        transitionHold = max(0, transitionHold - 1)
    }

    func notePreviewLayoutChanged(to size: CGSize) {
        guard size.width > 1, size.height > 1, size != lastLayoutSize else { return }
        lastLayoutSize = size
        beginUnmappedTransition()
        layoutToken += 1
        let token = layoutToken
        Task { @MainActor in
            guard self.layoutToken == token else { return }
            self.endUnmappedTransition()
        }
    }

    /// Switching glasses is only allowed while fully disconnected, so a live
    /// camera can never be orphaned by a swap.
    var usesRealGlasses: Bool { adapter is MetaGlassesAdapter }
    var usesPhoneCamera: Bool { adapter is PhoneCameraAdapter }
    var cameraSourceName: String { usesRealGlasses ? "Meta glasses" : "iPhone camera" }

    var canSwitchAdapter: Bool { activity == .idle && state == .disconnected }

    @discardableResult
    func switchAdapter(to newAdapter: GlassesAdapter) -> Bool {
        guard canSwitchAdapter else { return false }
        adapter.onFrame = nil
        adapter = newAdapter
        attach(newAdapter)
        notice = nil
        latestFrame = nil; resetFrameStats()
        return true
    }

    private func attach(_ adapter: GlassesAdapter) {
        adapter.onSessionStabilityChanged = { [weak self] stable in
            guard let self else { return }
            self.sessionStable = stable
            if !stable {
                self.latestFrame = nil
                self.previewHoldText = FaceBlurBudget.withheldText
            }
        }
        adapter.onFrame = { [weak self] frame in
            guard let self, self.state == .previewActive, self.transitionHold == 0, self.sessionStable else { return }
            let source: FrameSource = if self.usesPhoneCamera {
                .phoneCamera
            } else if self.usesRealGlasses {
                .metaGlasses
            } else {
                .mock
            }
            guard let raw = FramePixels.rawFrame(from: frame, source: source) else {
                self.latestFrame = nil
                self.previewHoldText = FaceBlurBudget.withheldText
                return
            }
            self.pipeline.submit(
                raw,
                preview: { [weak self] released in
                    guard let self, self.state == .previewActive, self.transitionHold == 0, self.sessionStable else { return }
                    if let released {
                        if self.frameSequence == 0 && self.usesPhoneCamera {
                            NSLog("[CollectiveVision] Rear preview %d x %d", released.width, released.height)
                        }
                        self.frameSequence += 1
                        self.latestFrame = released
                        self.previewHoldText = nil
                        self.recordFrameStats(width: released.width, height: released.height)
                    } else {
                        self.latestFrame = nil
                        self.previewHoldText = FaceBlurBudget.withheldText
                    }
                },
                detectObjects: { _ in },
                readText: { _ in },
                readBarcode: { _ in }
            )
        }
    }

    // MARK: - Video stats (what actually arrives from the glasses)

    /// e.g. "504×896 · 23 fps", updated about once a second while live.
    private(set) var videoStatsText: String?
    private var statsWindowStart: Date?
    private var statsFrameCount = 0

    private func recordFrameStats(width: Int, height: Int) {
        let now = Date()
        if statsWindowStart == nil { statsWindowStart = now }
        statsFrameCount += 1
        let elapsed = now.timeIntervalSince(statsWindowStart ?? now)
        guard elapsed >= 1 else { return }
        let fps = Int((Double(statsFrameCount) / elapsed).rounded())
        videoStatsText = "\(width)×\(height) · \(fps) fps"
        statsWindowStart = now
        statsFrameCount = 0
    }

    private func resetFrameStats() {
        videoStatsText = nil
        statsWindowStart = nil
        statsFrameCount = 0
    }

    // MARK: - What the screen shows

    var connectionText: String {
        switch state {
        case .disconnected: return "\(cameraSourceName) disconnected"
        case .connected: return "\(cameraSourceName) ready"
        case .sessionActive: return "\(cameraSourceName) session active"
        case .previewActive: return "\(cameraSourceName) live preview active"
        case .failed: return "Needs attention"
        }
    }

    /// What the camera indicator must show. Kept separate from errors so a failed
    /// shutdown never reads as "camera off" before the adapter confirms it.
    enum CameraStatus: Equatable {
        case inactive
        case live
        /// Shutdown failed before the preview was confirmed stopped.
        case unconfirmed
    }

    var cameraStatus: CameraStatus {
        if state == .previewActive { return .live }
        if case .failed = state, cleanupFrom == .previewActive { return .unconfirmed }
        return .inactive
    }

    var isCameraLive: Bool { state == .previewActive }

    /// True whenever the camera is, or may still be, running. Drives the app-wide indicator.
    var cameraNeedsIndicator: Bool { cameraStatus != .inactive }

    var cameraText: String {
        switch cameraStatus {
        case .live: return "Camera live — preview running"
        case .unconfirmed: return "Camera may still be on — shutdown not confirmed"
        case .inactive: return "Camera inactive — no preview running"
        }
    }

    var errorText: String? {
        if case .failed(let message) = state { return message }
        return nil
    }

    var canOpenEyes: Bool { activity == .idle && state == .disconnected }
    var canStartVision: Bool { activity == .idle && (state == .connected || state == .sessionActive) }
    var canPauseVision: Bool { activity == .idle && state == .previewActive }
    var canCloseEyes: Bool {
        guard activity == .idle else { return false }
        switch state {
        case .disconnected: return false
        case .connected, .sessionActive, .previewActive, .failed: return true
        }
    }

    // MARK: - Actions

    func openEyes() async {
        guard canOpenEyes else { return }
        notice = nil
        activity = .connecting
        defer { activity = .idle }
        do {
            try await adapter.connect()
            apply(.deviceConnected)
        } catch {
            notice = message(for: error, fallback: .deviceUnavailable)
        }
    }

    func startVision() async {
        guard canStartVision else { return }
        notice = nil
        activity = .starting
        defer { activity = .idle }
        do {
            if state == .connected {
                try await adapter.startSession()
                apply(.sessionStarted)
            }
            try await adapter.startPreview()
            apply(.previewStarted)
        } catch {
            // The device is still connected, so say so rather than showing a false error state.
            notice = message(for: error, fallback: .previewFailed)
        }
    }

    func pauseVision() async {
        guard canPauseVision else { return }
        notice = nil
        activity = .pausing
        defer { activity = .idle }
        do {
            try await adapter.stopPreview()
            apply(.previewStopped)
            latestFrame = nil; resetFrameStats()
        } catch {
            notice = "Couldn't pause vision. Try again or Close Eyes."
        }
    }

    /// Ordered teardown: stop preview, end session, then disconnect.
    func closeEyes() async {
        guard canCloseEyes else { return }
        notice = nil
        activity = .closing
        defer { activity = .idle }

        var step: VisionSessionState
        if case .failed = state {
            step = cleanupFrom ?? .connected
            state = step
        } else {
            step = state
        }

        do {
            if step == .previewActive {
                try await adapter.stopPreview()
                apply(.previewStopped)
                latestFrame = nil; resetFrameStats()
                step = .sessionActive
            }
            if step == .sessionActive {
                try await adapter.endSession()
                apply(.sessionEnded)
                step = .connected
            }
            if step == .connected {
                try await adapter.disconnect()
                apply(.deviceDisconnected)
            }
            cleanupFrom = nil
        } catch {
            cleanupFrom = step
            apply(.operationFailed(message: GlassesAdapterError.teardownFailed.userMessage))
        }
    }

    func dismissNotice() { notice = nil }

    // MARK: - Helpers

    private func apply(_ event: VisionSessionEvent) {
        state = reduceVisionSession(state, event)
    }

    private func message(for error: Error, fallback: GlassesAdapterError) -> String {
        let base = (error as? GlassesAdapterError)?.userMessage ?? fallback.userMessage
        guard let detail = adapter.problemDetail, !detail.isEmpty else { return base }
        return "\(base) \(detail)"
    }
}
