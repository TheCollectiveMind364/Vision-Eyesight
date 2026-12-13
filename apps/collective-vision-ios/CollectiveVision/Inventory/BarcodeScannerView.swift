import SwiftUI
import VisionKit

struct BarcodeScannerView: UIViewControllerRepresentable {
    /// Live VisionKit scanner. It stays in the app. Draft PR #104 is the change that
    /// gates this camera; this file does not remove it and does not add a switch that turns it on.
    let onScan: (DecodedBarcode) -> Void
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
        let onScan: (DecodedBarcode) -> Void
        let onCancel: () -> Void
        private var didScan = false

        init(onScan: @escaping (DecodedBarcode) -> Void, onCancel: @escaping () -> Void) {
            self.onScan = onScan
            self.onCancel = onCancel
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !didScan else { return }
            for item in addedItems {
                if case .barcode(let barcode) = item, let value = barcode.payloadStringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty {
                    didScan = true
                    dataScanner.stopScanning()
                    let symbology = BarcodeSymbologyNormalizer.normalize(barcode.observation.symbology.rawValue)
                    onScan(DecodedBarcode(value: value, symbology: symbology))
                    return
                }
            }
        }
    }
}
