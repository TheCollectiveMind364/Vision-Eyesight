// Real Meta Wearables Device Access Toolkit adapter.
// Streams camera frames from the glasses to this phone only.
// Nothing is recorded, saved, or uploaded.
//
// Requires the Meta DAT SPM packages (MWDATCore, MWDATCamera) and a successful
// Wearables.configure() + registration via the Meta AI app.
// Fail-closed: unknown capabilities stay unavailable; permission denial stops the stream.

import MWDATCamera
import MWDATCore
import UIKit

@MainActor
final class MetaGlassesAdapter: GlassesAdapter {
    private(set) var capabilities = GlassesCapabilitySnapshot(
        availability: [.cameraStream: .permissionRequired]
    )

    var onFrame: (@MainActor (UIImage) -> Void)?

    private let wearables: WearablesInterface
    private var session: DeviceSession?
    private var camera: Camera?
    private var stream: Stream?
    private var frameToken: AnyListenerToken?
    private var isPreviewRunning = false

    init(wearables: WearablesInterface = Wearables.shared) {
        self.wearables = wearables
    }

    // MARK: - GlassesAdapter

    func connect() async throws {
        // Discovery and registration are handled by MetaWearablesConnectionModel.
        // Confirm at least one device is known before claiming connected.
        let devices = try await wearables.devices()
        guard !devices.isEmpty else {
            throw GlassesAdapterError.deviceUnavailable
        }
        capabilities.set(.available, for: .cameraStream)
    }

    func startSession() async throws {
        if session != nil { return }

        let selector = AutoDeviceSelector(wearables: wearables)
        let newSession = try wearables.createSession(deviceSelector: selector)
        let states = newSession.stateStream()
        try newSession.start()

        // Wait until the session reaches .started or fails.
        for await state in states {
            if state == .started {
                session = newSession
                return
            }
            if state == .stopped {
                throw GlassesAdapterError.deviceUnavailable
            }
        }
        throw GlassesAdapterError.deviceUnavailable
    }

    func startPreview() async throws {
        guard let session else {
            throw GlassesAdapterError.previewFailed
        }

        // Camera permission is required. Request through the Meta AI app if needed.
        let status = try await wearables.checkPermissionStatus(.camera)
        if status != .granted {
            let granted = try await wearables.requestPermission(.camera)
            guard granted == .granted else {
                capabilities.set(.permissionRequired, for: .cameraStream)
                throw GlassesAdapterError.previewFailed
            }
        }
        capabilities.set(.available, for: .cameraStream)

        // Low resolution, raw codec — minimal data, local delivery only.
        let config = StreamConfiguration(
            videoCodec: .raw,
            resolution: .low,
            frameRate: 15
        )

        let newCamera = try session.addCamera(config: config)
        let newStream = newCamera.stream

        // Deliver frames only to the onFrame callback. No disk, no network.
        frameToken = newStream.videoFramePublisher.listen { [weak self] frame in
            guard let image = frame.makeUIImage() else { return }
            Task { @MainActor in
                self?.onFrame?(image)
            }
        }

        newStream.start()
        camera = newCamera
        stream = newStream
        isPreviewRunning = true
    }

    func stopPreview() async throws {
        isPreviewRunning = false
        stream?.stop()
        frameToken = nil
        stream = nil
        // Camera remains attached to the session; it will be released with the session.
        camera = nil
    }

    func endSession() async throws {
        if isPreviewRunning {
            try await stopPreview()
        }
        session?.stop()
        session = nil
        camera = nil
        stream = nil
        frameToken = nil
    }

    func disconnect() async throws {
        try await endSession()
        capabilities.set(.unavailable, for: .cameraStream)
    }
}
