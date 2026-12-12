// Real glasses: streams the camera of a registered Meta pair through Meta's
// Wearables Device Access Toolkit (MWDATCore + MWDATCamera).
//
// Every step is confirmed by the SDK before it returns, matching the rule in
// FIRST_SCREEN_UI_SPEC.md that the screen only changes after the device confirms.
// Stopping the preview stops the SDK stream and the camera, not just the frames.

import MWDATCamera
import MWDATCore
import UIKit

@MainActor
final class MetaGlassesAdapter: GlassesAdapter {
    private(set) var capabilities = GlassesCapabilitySnapshot.unknown
    var onFrame: (@MainActor (UIImage) -> Void)?

    /// The most recent SDK problem in plain words, for the Vision screen.
    private(set) var lastProblem: String?
    var problemDetail: String? { lastProblem }

    private let wearables: WearablesInterface
    private var session: DeviceSession?
    private var camera: Camera?
    private var tokens: [any AnyListenerToken] = []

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
        do {
            let session = try wearables.createSession(deviceSelector: AutoDeviceSelector(wearables: wearables))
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
            throw fail("Couldn't start a session with the glasses: \(describe(error))", .deviceUnavailable)
        }
    }

    func startPreview() async throws {
        guard let session else { throw fail("No active glasses session.", .previewFailed) }
        do {
            let config = StreamConfiguration(videoCodec: .raw, resolution: .low, frameRate: 15)
            guard let camera = try session.addCamera(config: config) else {
                capabilities.set(.unavailable, for: .cameraStream)
                throw fail("These glasses didn't offer a camera stream.", .previewFailed)
            }
            self.camera = camera

            tokens.append(camera.stream.videoFramePublisher.listen { [weak self] frame in
                guard let image = frame.makeUIImage() else { return }
                Task { @MainActor [weak self] in self?.onFrame?(image) }
            })
            tokens.append(camera.stream.errorPublisher.listen { [weak self] error in
                let text = error.description
                Task { @MainActor [weak self] in self?.lastProblem = "Glasses camera: \(text)" }
            })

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
            throw fail("The glasses didn't confirm the \(label) in time. Make sure they're on your face, unfolded, and charged.",
                       label == "session" ? .deviceUnavailable : .previewFailed)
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
