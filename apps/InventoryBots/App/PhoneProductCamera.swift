#if os(iOS)
import AVFoundation
import CoreImage
import Foundation

/// Preview privacy checks and product reading run on separate serial queues.
/// A single read can be in flight without stopping the live preview. The lock
/// only guards revocation so a pending start/recognition can be cancelled
/// immediately from the main actor, without waiting for Vision.
final class PhoneProductCamera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    enum Event: Sendable {
        case preview(CheckedProductFrame)
        case shielded(String)
        case observation(CameraConversation.Reading, ProductObservation?)
        case failure(String)
    }
    typealias Receiver = @MainActor @Sendable (UUID, Event) -> Void

    private let queue = DispatchQueue(label: "org.collective.InventoryBots.camera", qos: .userInitiated)
    private let analysis = DispatchQueue(label: "org.collective.InventoryBots.reader", qos: .userInitiated)
    private let session = AVCaptureSession()
    private let images = CIContext(options: [.cacheIntermediates: false])
    private var rotation: AVCaptureDevice.RotationCoordinator?
    private var angleObserver: NSKeyValueObservation?
    private var observations = [NSObjectProtocol]()
    private let lock = NSLock()
    private var current: UUID?
    private var previewID: UUID?
    private var deliver: Receiver?
    private var previous = 0.0

    private func active(_ id: UUID) -> Bool { lock.withLock { current == id } }

    func start(_ id: UUID, receive: @escaping Receiver) {
        lock.withLock { current = id }
        queue.async { [self] in
            tearDown()
            guard active(id) else { return }
            guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized,
                  let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else {
                send(.failure("The rear camera isn’t available. Check camera access or try again on an iPhone."), id, receive)
                return
            }
            if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
            session.addInput(input)
            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            guard session.canAddOutput(output) else {
                tearDown()
                send(.failure("I couldn’t start the camera preview."), id, receive)
                return
            }
            session.addOutput(output)
            guard let connection = output.connection(with: .video) else {
                tearDown()
                send(.failure("No rear camera connection. Try again."), id, receive)
                return
            }
            // The preview and the reader consume exactly the same rotated pixels.
            let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
            rotation = coordinator
            let angle = coordinator.videoRotationAngleForHorizonLevelCapture
            guard connection.isVideoRotationAngleSupported(angle) else {
                tearDown()
                send(.failure("Hold the phone upright and restart the camera."), id, receive)
                return
            }
            connection.videoRotationAngle = angle
            angleObserver = coordinator.observe(\.videoRotationAngleForHorizonLevelCapture, options: [.new]) { [weak self] _, change in
                guard let self, let next = change.newValue else { return }
                self.queue.async { [weak self] in
                    guard let self, self.active(id), let connection = self.session.outputs.first?.connection(with: .video),
                          connection.isVideoRotationAngleSupported(next) else { return }
                    connection.videoRotationAngle = next
                }
            }
            for name in [AVCaptureSession.runtimeErrorNotification, AVCaptureSession.wasInterruptedNotification] {
                observations.append(NotificationCenter.default.addObserver(forName: name, object: session, queue: nil) {
                    [weak self] _ in
                    self?.send(.failure("Camera interrupted. Start again when you’re ready."), id, receive)
                })
            }
            guard active(id) else { tearDown(); return }
            previewID = id
            deliver = receive
            previous = 0
            output.setSampleBufferDelegate(self, queue: queue)
            session.startRunning()
            if !active(id) { tearDown() }
            else if !session.isRunning {
                tearDown()
                send(.failure("Couldn’t start the rear camera. Close other camera apps and retry."), id, receive)
            }
        }
    }

    func stop() {
        lock.withLock { current = nil }
        queue.async { [self] in tearDown() }
    }

    private func tearDown() {
        previewID = nil
        deliver = nil
        angleObserver?.invalidate()
        angleObserver = nil
        rotation = nil
        for token in observations { NotificationCenter.default.removeObserver(token) }
        observations.removeAll()
        for output in session.outputs {
            (output as? AVCaptureVideoDataOutput)?.setSampleBufferDelegate(nil, queue: nil)
        }
        if session.isRunning { session.stopRunning() }
        for output in session.outputs { session.removeOutput(output) }
        for input in session.inputs { session.removeInput(input) }
        images.clearCaches()
    }

    private func send(_ event: Event, _ id: UUID, _ receive: @escaping Receiver) {
        guard active(id) else { return }
        Task { @MainActor [weak self] in
            guard self?.active(id) == true else { return }
            receive(id, event)
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard output === session.outputs.first, let id = previewID, active(id), let deliver else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - previous >= 0.10 else { return }
        previous = now
        autoreleasepool {
            guard let buffer = CMSampleBufferGetImageBuffer(sample) else {
                send(.shielded("Waiting for a clear view."), id, deliver)
                return
            }
            let pixels = CIImage(cvPixelBuffer: buffer)
            guard let raw = images.createCGImage(pixels, from: pixels.extent, format: .RGBA8,
                                                  colorSpace: CGColorSpaceCreateDeviceRGB(), deferred: false) else {
                send(.shielded("Couldn’t read the frame."), id, deliver)
                return
            }
            do {
                let frame = try CheckedProductFrame.check(raw)
                send(.preview(frame), id, deliver)
            } catch CheckedProductFrame.Blocked.face {
                send(.shielded("Preview hidden. Keep people out of the frame."), id, deliver)
            } catch {
                send(.shielded("Privacy check unavailable. Point at one product and retry."), id, deliver)
            }
        }
    }

    func read(_ frame: CheckedProductFrame, request: CameraConversation.Reading, for id: UUID,
              receive: @escaping Receiver) {
        analysis.async { [self] in
            guard active(id) else { return }
            autoreleasepool {
                let observation = try? frame.read { self.active(id) }
                send(.observation(request, observation), id, receive)
            }
        }
    }
}
#endif
