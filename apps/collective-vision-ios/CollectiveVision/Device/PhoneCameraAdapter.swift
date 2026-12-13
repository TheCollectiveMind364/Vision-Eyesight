// Built-in iPhone camera source. It shares the same frame callback used by Meta glasses,
// so inventory barcode/OCR recognition does not depend on which camera is selected.

@preconcurrency import AVFoundation
import CoreImage
import UIKit

@MainActor
final class PhoneCameraAdapter: NSObject, GlassesAdapter {
    let capabilities = GlassesCapabilitySnapshot(
        availability: [.cameraStream: .available]
    )

    var onFrame: (@MainActor (UIImage) -> Void)?
    private(set) var problemDetail: String?

    private let captureSession = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let captureQueue = DispatchQueue(label: "com.collectivemind.vision.iphone-camera")
    private var isConfigured = false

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
                captureSession.commitConfiguration()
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
                captureSession.commitConfiguration()
                throw GlassesAdapterError.deviceUnavailable
            }
            captureSession.addOutput(videoOutput)
            captureSession.commitConfiguration()
            isConfigured = true
        } catch {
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
        await withCheckedContinuation { continuation in
            captureQueue.async {
                if !session.isRunning { session.startRunning() }
                continuation.resume()
            }
        }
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
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }
        let image = UIImage(cgImage: cgImage)
        Task { @MainActor [weak self] in
            self?.onFrame?(image)
        }
    }
}
