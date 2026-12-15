import ImageIO
import PhotosUI
import SwiftUI
import UIKit
import Vision

/// Barcodes are read from a still photo after FramePrivacyGate.
/// The system live scanner is preserved, not compiled, under docs/privacy/preserved/.
struct BarcodeScannerView: View {
    let onScan: (String) -> Void
    let onCancel: () -> Void
    @State private var photo: PhotosPickerItem?
    @State private var message = "Choose a photo. Faces are blurred on this device before the barcode is read."

    var body: some View {
        VStack(spacing: 16) {
            Text(message)
                .font(.body)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            PhotosPicker(selection: $photo, matching: .images) {
                Label("Choose barcode photo", systemImage: "photo")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal)
            Button("Cancel", action: onCancel)
        }
        .padding()
        .onChange(of: photo) { _, item in
            Task { await read(item) }
        }
    }

    private func read(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        message = "Reading the barcode on this device…"
        do {
            let thumbnailOptions: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 2048,
            ]
            guard let data = try await item.loadTransferable(type: Data.self),
                  let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
                message = "That photo could not be opened."
                return
            }
            let image = UIImage(cgImage: cgImage)
            guard let raw = FramePixels.rawFrame(from: image, source: .stillPhoto) else {
                message = FaceBlurBudget.withheldText
                return
            }
            let payload: String? = await withCheckedContinuation { continuation in
                var resumed = false
                func finish(_ value: String?) {
                    guard !resumed else { return }
                    resumed = true
                    continuation.resume(returning: value)
                }
                FramePrivacyDispatch.submitOffMain(
                    raw,
                    pipeline: LiveFramePipeline(gate: FramePrivacyGate()),
                    preview: { released in
                        if released == nil {
                            message = FaceBlurBudget.withheldText
                            finish(nil)
                        }
                    },
                    readBarcode: { frame in
                        finish(Self.barcode(in: frame))
                    }
                )
            }
            if let payload, !payload.isEmpty {
                onScan(payload)
            } else if message != FaceBlurBudget.withheldText {
                message = "No barcode was found in the blurred photo."
            }
        } catch {
            message = "Barcode reading failed. You can still enter the code manually."
        }
    }

    private static func barcode(in frame: ReleasedFrame) -> String? {
        guard let cgImage = frame.cgImage else { return nil }
        let request = VNDetectBarcodesRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
        try? handler.perform([request])
        return request.results?.compactMap(\.payloadStringValue).first { !$0.isEmpty }
    }
}
