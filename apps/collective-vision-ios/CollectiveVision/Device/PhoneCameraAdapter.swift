// Built-in iPhone camera source. It shares the same frame callback used by Meta glasses,
// so inventory barcode/OCR recognition does not depend on which camera is selected.

@preconcurrency import AVFoundation
import CoreImage
import os
import UIKit

/// Capture-queue epoch. Bumping it drops frames already in flight.
private final class FrameEpoch: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func current() -> Int {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func bump() {
        lock.lock()
        defer { lock.unlock() }
        value += 1
    }
}

@MainActor
final class PhoneCameraAdapter: NSObject, GlassesAdapter, AVCaptureVideoDataOutputSampleBufferDelegate {
    let capabilities = GlassesCapabilitySnapshot(
        availability: [.cameraStream: .available]
    )

    var onFrame: (@MainActor (UIImage) -> Void)?
    var onSessionStabilityChanged: (@MainActor (Bool) -> Void)?
    private(set) var problemDetail: String?

    private nonisolated let extraTurns = OSAllocatedUnfairLock(initialState: 0)

    func rotateClockwise() {
        extraTurns.withLock { $0 = ($0 + 1) % 4 }
    }

    private nonisolated let context = CIContext()
    private let captureSession = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let captureQueue = DispatchQueue(label: "com.collectivemind.vision.iphone-camera")
    private var isConfigured = false
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    private var rotationObservation: NSKeyValueObservation?
    private var sessionObservers: [NSObjectProtocol] = []
    nonisolated private let frameEpoch = FrameEpoch()
    private var appliedAngle: CGFloat?

    func connect() async throws {
        problemDetail = nil
        let authorization = AVCaptureDevice.authorizationStatus(for: .video)
        let granted: Bool
        switch authorization {
        case .authorized:
            granted = true
        case .notDetermined:
            granted = await AVCaptureDevice.requestAccess(for: .video)
        case .denied, .restricted:
            granted = false
        @unknown default:
            granted = false
        }
        guard granted else {
            problemDetail = "Allow camera access in iPhone Settings to use the built-in camera."
            throw GlassesAdapterError.deviceUnavailable
        }

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            problemDetail = "This iPhone does not report an available rear camera."
            throw GlassesAdapterError.deviceUnavailable
        }

        do {
            captureSession.beginConfiguration()
            captureSession.sessionPreset = .high
            let input = try AVCaptureDeviceInput(device: camera)
            guard captureSession.canAddInput(input) else {
                throw GlassesAdapterError.deviceUnavailable
            }
            captureSession.addInput(input)

            videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.setSampleBufferDelegate(self, queue: captureQueue)
            guard captureSession.canAddOutput(videoOutput) else {
                captureSession.removeInput(input)
                throw GlassesAdapterError.deviceUnavailable
            }
            captureSession.addOutput(videoOutput)
            captureSession.commitConfiguration()
            isConfigured = true
            installCaptureObservers(device: camera)
            applyHorizonRotation()
        } catch {
            captureSession.commitConfiguration()
            if let detail = (error as? LocalizedError)?.errorDescription {
                problemDetail = detail
            }
            throw error
        }
    }

    func startSession() async throws {
        guard isConfigured else { throw GlassesAdapterError.deviceUnavailable }
    }

    func startPreview() async throws {
        guard isConfigured else { throw GlassesAdapterError.previewFailed }
        let session = captureSession
        let running = await withCheckedContinuation { continuation in
            captureQueue.async {
                if !session.isRunning { session.startRunning() }
                continuation.resume(returning: session.isRunning)
            }
        }
        guard running else {
            problemDetail = "Rear camera could not start. Close Camera, then try again."
            throw GlassesAdapterError.previewFailed
        }
        NSLog("[CollectiveVision] Rear camera session started")
    }

    func stopPreview() async throws {
        let session = captureSession
        await withCheckedContinuation { continuation in
            captureQueue.async {
                if session.isRunning { session.stopRunning() }
                continuation.resume()
            }
        }
    }

    func endSession() async throws {
        try await stopPreview()
    }

    func disconnect() async throws {
        onFrame = nil
        rotationObservation?.invalidate()
        rotationObservation = nil
        rotationCoordinator = nil
        let center = NotificationCenter.default
        sessionObservers.forEach { center.removeObserver($0) }
        sessionObservers.removeAll()
        guard isConfigured else { return }
        captureSession.beginConfiguration()
        captureSession.removeOutput(videoOutput)
        for input in captureSession.inputs { captureSession.removeInput(input) }
        captureSession.commitConfiguration()
        isConfigured = false
    }

    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        let epoch = frameEpoch.current()
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        guard frameEpoch.current() == epoch else { return }
        // #93 keeps a portrait-only interface and a fixed rear camera. The connection
        // angle comes from AVCaptureDevice.RotationCoordinator. This does not unlock
        // landscape. Rotate 90° applies one extra quarter-turn when that angle is wrong
        // on a folding phone. The buffer is still raw ingress for FramePrivacyGate.
        let raw = CIImage(cvPixelBuffer: pixelBuffer)
        let turns = extraTurns.withLock { $0 }
        let orientations: [CGImagePropertyOrientation] = [.up, .right, .down, .left]
        let ciImage = turns == 0 ? raw : raw.oriented(orientations[turns])
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }
        let image = UIImage(cgImage: cgImage)
        let seen = epoch
        // Raw ingress only. VisionViewModel.attach submits this image to FramePrivacyGate.
        Task { @MainActor [weak self] in
            guard let self, self.frameEpoch.current() == seen else { return }
            self.onFrame?(image)
        }
    }

    private func installCaptureObservers(device: AVCaptureDevice) {
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
        rotationCoordinator = coordinator
        rotationObservation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in
                self?.applyHorizonRotation()
            }
        }
        let center = NotificationCenter.default
        sessionObservers.append(center.addObserver(forName: AVCaptureSession.wasInterruptedNotification, object: captureSession, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.suspendCapture() }
        })
        sessionObservers.append(center.addObserver(forName: AVCaptureSession.interruptionEndedNotification, object: captureSession, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.applyHorizonRotation() }
        })
        sessionObservers.append(center.addObserver(forName: AVCaptureSession.runtimeErrorNotification, object: captureSession, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.suspendCapture() }
        })
    }

    private func suspendCapture() {
        frameEpoch.bump()
        onSessionStabilityChanged?(false)
    }

    /// Portrait interface stays locked (#93). The coordinator supplies the angle
    /// for the outer and inner displays of a folding phone. Landscape is not implemented.
    /// A missing or unsupported angle withholds the preview. No device test is claimed.
    private func applyHorizonRotation() {
        guard let angle = rotationCoordinator?.videoRotationAngleForHorizonLevelPreview else {
            suspendCapture()
            problemDetail = "The camera could not be aligned to this display, so the preview stayed off."
            return
        }
        if angle == appliedAngle { return }
        suspendCapture()
        guard let connection = videoOutput.connection(with: .video), connection.isVideoRotationAngleSupported(angle) else {
            problemDetail = "The camera could not be aligned to this display, so the preview stayed off."
            return
        }
        connection.videoRotationAngle = angle
        appliedAngle = angle
        onSessionStabilityChanged?(true)
    }
}
