// Real glasses: streams the camera of a registered Meta pair through Meta's
// Wearables Device Access Toolkit (MWDATCore + MWDATCamera).
//
// Every step is confirmed by the SDK before it returns, matching the rule in
// FIRST_SCREEN_UI_SPEC.md that the screen only changes after the device confirms.
// Stopping the preview stops the SDK stream and the camera, not just the frames.

import MWDATCamera
import MWDATCore
import UIKit

/// Video quality requested from the glasses. The SDK adapts bitrate within it.
/// Over Bluetooth, Medium is usually the most that streams smoothly; High is
/// 720×1280 and may need the Wi-Fi link.
enum GlassesStreamQuality: String, CaseIterable, Identifiable, Sendable {
    case low, medium, high

    static let storageKey = "glassesStreamQuality"
    static var saved: GlassesStreamQuality {
        UserDefaults.standard.string(forKey: storageKey).flatMap(GlassesStreamQuality.init) ?? .medium
    }

    var id: String { rawValue }

    var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }

    var resolution: StreamingResolution {
        switch self {
        case .low: return .low
        case .medium: return .medium
        case .high: return .high
        }
    }

    var frameRate: UInt {
        switch self {
        case .low: return 15
        case .medium: return 24
        case .high: return 30
        }
    }
}

@MainActor
final class MetaGlassesAdapter: GlassesAdapter {
    private(set) var capabilities = GlassesCapabilitySnapshot.unknown
    var onFrame: (@MainActor (UIImage) -> Void)?
    var onSessionStabilityChanged: (@MainActor (Bool) -> Void)?

    /// The most recent SDK problem in plain words, for the Vision screen.
    private(set) var lastProblem: String?
    var problemDetail: String? { lastProblem }

    private let wearables: WearablesInterface
    private var session: DeviceSession?
    private var camera: Camera?
    private var tokens: [any AnyListenerToken] = []
    /// Last camera stream state and error the SDK reported, for timeout explanations.
    private var lastStreamState: String?
    private var lastStreamError: String?
    /// Quality used for the current or most recent stream.
    private var streamQuality: GlassesStreamQuality = .medium

    /// How long to wait for the glasses to confirm a step.
    var stepTimeout: Duration = .seconds(20)

    init(wearables: WearablesInterface) {
        self.wearables = wearables
    }

    // MARK: - GlassesAdapter

    /// Checks registration, that a pair of glasses is available, and camera permission.
    func connect() async throws {
        lastProblem = nil
        guard wearables.registrationState == .registered else {
            throw fail("Not registered with Meta yet. Tap Connect Meta Glasses first.", .deviceUnavailable)
        }
        guard !wearables.devices.isEmpty else {
            throw fail("No glasses found. Make sure they're on and connected in the Meta AI app.", .deviceUnavailable)
        }
        do {
            var status = try await wearables.checkPermissionStatus(.camera)
            if status != .granted {
                // Opens the Meta AI app so the wearer can allow camera access.
                status = try await wearables.requestPermission(.camera)
            }
            guard status == .granted else {
                capabilities.set(.permissionRequired, for: .cameraStream)
                throw fail("Camera access wasn't allowed in the Meta AI app.", .deviceUnavailable)
            }
        } catch let error as GlassesAdapterError {
            throw error
        } catch {
            throw fail("Couldn't check camera permission: \(error.localizedDescription)", .deviceUnavailable)
        }
        capabilities.set(.available, for: .cameraStream)
    }

    func startSession() async throws {
        let selector = AutoDeviceSelector(wearables: wearables)
        // Glasses can take a few seconds to become eligible after the app opens or
        // after they're put on. Wait for one instead of failing straight away.
        guard await waitForEligibleDevice(selector) else {
            throw fail(eligibilityProblem(), .deviceUnavailable)
        }
        do {
            let session = try wearables.createSession(deviceSelector: selector)
            self.session = session
            try session.start()
            try await waitFor(session.statePublisher, current: session.state, label: "session") { state in
                switch state {
                case .started: return .done
                case .stopped, .stopping: return .failed
                default: return .waiting
                }
            }
        } catch let error as GlassesAdapterError {
            session?.stop(); session = nil
            throw error
        } catch {
            session?.stop(); session = nil
            if let sessionError = error as? DeviceSessionError, sessionError == .noEligibleDevice {
                throw fail(eligibilityProblem(), .deviceUnavailable)
            }
            throw fail("Couldn't start a session with the glasses: \(describe(error))", .deviceUnavailable)
        }
    }

    func startPreview() async throws {
        guard let session else { throw fail("No active glasses session.", .previewFailed) }
        do {
            let quality = GlassesStreamQuality.saved
            streamQuality = quality
            let config = StreamConfiguration(videoCodec: .raw, resolution: quality.resolution, frameRate: quality.frameRate)
            guard let camera = try session.addCamera(config: config) else {
                capabilities.set(.unavailable, for: .cameraStream)
                throw fail("These glasses didn't offer a camera stream.", .previewFailed)
            }
            self.camera = camera

            tokens.append(camera.stream.videoFramePublisher.listen { [weak self] frame in
                guard let image = frame.makeUIImage() else { return }
                // Raw ingress only. VisionViewModel.attach submits this image to FramePrivacyGate.
                Task { @MainActor [weak self] in self?.onFrame?(image) }
            })
            tokens.append(camera.stream.errorPublisher.listen { [weak self] error in
                let text = error.description
                Task { @MainActor [weak self] in self?.lastStreamError = text }
            })
            tokens.append(camera.stream.statePublisher.listen { [weak self] state in
                let text = String(describing: state)
                Task { @MainActor [weak self] in self?.lastStreamState = text }
            })

            lastStreamState = nil
            lastStreamError = nil
            camera.stream.start()
            try await waitFor(camera.stream.statePublisher, current: camera.stream.state, label: "camera stream") { state in
                switch state {
                case .streaming: return .done
                case .stopped: return .failed
                default: return .waiting
                }
            }
        } catch let error as GlassesAdapterError {
            await tearDownCamera()
            throw error
        } catch {
            await tearDownCamera()
            throw fail("Camera stream couldn't start: \(describe(error))", .previewFailed)
        }
    }

    func stopPreview() async throws {
        await tearDownCamera()
    }

    func endSession() async throws {
        await tearDownCamera()
        session?.stop()
        session = nil
    }

    /// Nothing to release: the glasses stay paired with the Meta AI app.
    func disconnect() async throws {}

    // MARK: - Eligibility

    /// How long to wait for the SDK to pick an eligible pair before explaining why not.
    var eligibilityTimeout: Duration = .seconds(10)

    private func waitForEligibleDevice(_ selector: AutoDeviceSelector) async -> Bool {
        if selector.activeDevice != nil { return true }
        let timeout = eligibilityTimeout
        return await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                for await device in selector.activeDeviceStream() where device != nil { return true }
                return false
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return false
            }
            let first = await group.next() ?? false
            group.cancelAll()
            return first
        }
    }

    /// Explains, from what the SDK reports, why no pair of glasses is eligible.
    private func eligibilityProblem() -> String {
        let devices = wearables.devices.compactMap { wearables.deviceForIdentifier($0) }
        guard !devices.isEmpty else {
            return "No glasses found. Open the Meta AI app, make sure your glasses show as connected, then try again."
        }
        var reasons: [String] = []
        for device in devices {
            let name = device.nameOrId()
            switch device.compatibility() {
            case .deviceUpdateRequired:
                reasons.append("\(name) needs a software update in the Meta AI app (glasses and the developer app on the glasses).")
            case .sdkUpdateRequired:
                reasons.append("\(name) needs a newer version of Collective Vision.")
            case .undefined:
                reasons.append("\(name) hasn't reported compatibility yet. Keep the Meta AI app open for a moment.")
            case .compatible:
                break
            @unknown default:
                reasons.append("\(name) reported an unrecognized compatibility state.")
            }
            switch device.linkState {
            case .disconnected:
                reasons.append("\(name) isn't connected to this app. Check Bluetooth is on and allowed for Collective Vision in iPhone Settings.")
            case .connecting:
                reasons.append("\(name) is still connecting.")
            case .connected:
                break
            }
            if device.hingeState == .closed { reasons.append("Unfold the arms of \(name).") }
            if device.donState == .doffed { reasons.append("Put \(name) on.") }
        }
        if reasons.isEmpty {
            reasons.append("Meta's toolkit didn't pick these glasses yet. Put them on with the arms open, wait a few seconds, and try again.")
        }
        return reasons.joined(separator: " ")
    }

    // MARK: - Helpers

    private func tearDownCamera() async {
        let old = tokens
        tokens = []
        for token in old { await token.cancel() }
        camera?.stream.stop()
        camera?.stop()
        camera = nil
    }

    private enum StepResult { case waiting, done, failed }

    /// Waits until the SDK reports a state that finishes the step, or times out.
    private func waitFor<T: Sendable>(
        _ publisher: any Announcer<T>,
        current: T,
        label: String,
        _ judge: @escaping @Sendable (T) -> StepResult
    ) async throws {
        let (stream, continuation) = AsyncStream<StepResult>.makeStream()
        // The state may already be final before we start listening.
        let now = judge(current)
        if now == .done { return }
        let token = publisher.listen { value in
            let result = judge(value)
            if result != .waiting { continuation.yield(result) }
        }
        let timeout = stepTimeout
        let timer = Task {
            try? await Task.sleep(for: timeout)
            continuation.yield(.failed)
        }
        defer { timer.cancel() }

        var outcome = StepResult.failed
        for await result in stream {
            outcome = result
            break
        }
        continuation.finish()
        await token.cancel()

        if outcome != .done {
            var text = "The glasses didn't confirm the \(label) in time."
            if label != "session" {
                if let lastStreamError { text += " Glasses reported: \(lastStreamError)." }
                text += " Last stream state: \(lastStreamState ?? "no update from glasses")."
                if streamQuality == .high {
                    text += " High quality may need a Wi-Fi link; try Medium."
                }
            } else {
                text += " Make sure they're on your face, unfolded, and charged."
            }
            throw fail(text, label == "session" ? .deviceUnavailable : .previewFailed)
        }
    }

    private func fail(_ text: String, _ error: GlassesAdapterError) -> GlassesAdapterError {
        lastProblem = text
        return error
    }

    private func describe(_ error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? String(describing: error)
    }
}
