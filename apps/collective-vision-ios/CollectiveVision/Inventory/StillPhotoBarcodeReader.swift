import Vision

/// Barcode values read from a still photo the person chose. This is not a live camera.
/// The image stays with the caller, which should drop it after recognition.
enum StillPhotoBarcodeReader {
    static let symbologies: [VNBarcodeSymbology] = [
        .ean13, .ean8, .upce, .code128, .code39, .qr, .pdf417, .aztec, .dataMatrix, .itf14,
    ]

    static func read(cgImage: CGImage, orientation: CGImagePropertyOrientation = .up) -> [DecodedBarcode] {
        let request = VNDetectBarcodesRequest()
        request.symbologies = symbologies
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return []
        }
        return (request.results ?? []).compactMap { observation in
            guard let value = observation.payloadStringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !value.isEmpty else { return nil }
            return DecodedBarcode(
                value: value,
                symbology: BarcodeSymbologyNormalizer.normalize(observation.symbology.rawValue)
            )
        }
    }
}
