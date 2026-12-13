import PhotosUI
import SwiftUI
import Vision
import VisionKit

/// Default builds read a barcode from a still photo that has passed through
/// FramePrivacyGate. The system live scanner remains in this file and is built
/// only when LiveScannerPolicy.allowUngatedSystemScanner is on.
struct BarcodeScannerView: View {
    let onScan: (String) -> Void
    let onCancel: () -> Void

    var body: some View {
        if LiveScannerPolicy.allowUngatedSystemScanner {
            UngatedSystemBarcodeScanner(onScan: onScan, onCancel: onCancel)
        } else {
            GatedStillBarcodeScanner(onScan: onScan, onCancel: onCancel)
        }
    }
}

private struct GatedStillBarcodeScanner: View {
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
            var payload: String?
            LiveFramePipeline(gate: FramePrivacyGate()).submit(
                raw,
                preview: { released in
                    if released == nil { message = FaceBlurBudget.withheldText }
                },
                detectObjects: { _ in },
                readText: { _ in },
                readBarcode: { frame in
                    payload = Self.barcode(in: frame)
                }
            )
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

/// Restored system scanner. Reachable only when the privacy gate's flag is on.
private struct UngatedSystemBarcodeScanner: View {
    let onScan: (String) -> Void
    let onCancel: () -> Void

    var body: some View {
        Group {
            if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                UngatedDataScannerRepresentable(onScan: onScan, onCancel: onCancel)
                    .ignoresSafeArea()
            } else {
                ContentUnavailableView(
                    "Scanner unavailable",
                    systemImage: "barcode.viewfinder",
                    description: Text("This device does not currently support live barcode scanning. You can still manage inventory manually.")
                )
            }
        }
    }
}

private struct UngatedDataScannerRepresentable: UIViewControllerRepresentable {
    let onScan: (String) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.barcode()],
            qualityLevel: .accurate,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {
        if DataScannerViewController.isSupported && DataScannerViewController.isAvailable && !controller.isScanning {
            try? controller.startScanning()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onScan: onScan, onCancel: onCancel)
    }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onScan: (String) -> Void
        let onCancel: () -> Void
        private var didScan = false

        init(onScan: @escaping (String) -> Void, onCancel: @escaping () -> Void) {
            self.onScan = onScan
            self.onCancel = onCancel
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !didScan else { return }
            for item in addedItems {
                if case .barcode(let barcode) = item, let value = barcode.payloadStringValue, !value.isEmpty {
                    didScan = true
                    dataScanner.stopScanning()
                    onScan(value)
                    return
                }
            }
        }
    }
}
