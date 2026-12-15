// End-to-end checks for the live count's real recognition path: images go through
// RealInventoryDetector (Apple Vision barcode + OCR) into CountSessionViewModel.

import CoreImage
import CoreImage.CIFilterBuiltins
import Testing
import UIKit
@testable import CollectiveVision

#if targetEnvironment(simulator)
/// Apple's barcode detector can't run in the iOS Simulator ("Could not create
/// inference context"); barcode tests run on a physical device only.
private let barcodeDetectionAvailable = false
#else
private let barcodeDetectionAvailable = true
#endif

@MainActor
@Suite("Live count recognition")
struct CountRecognitionTests {
    private let contact = SmithsWoodsCrossSeed.recognitionCatalog.first { $0.sku == "META-TEST-CONTACT-SOLUTION-001" }

    // MARK: Image helpers

    private func textImage(_ text: String) -> UIImage {
        let size = CGSize(width: 900, height: 300)
        return UIGraphicsImageRenderer(size: size, format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { _ in
            UIColor.white.setFill()
            UIRectFill(CGRect(origin: .zero, size: size))
            (text as NSString).draw(at: CGPoint(x: 40, y: 100), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 72), .foregroundColor: UIColor.black,
            ])
        }
    }

    private func qrImage(_ payload: String) -> UIImage {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payload.utf8)
        let output = filter.outputImage!.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
        let padded = output.composited(over: CIImage(color: .white).cropped(to: output.extent.insetBy(dx: -60, dy: -60)))
        let cg = CIContext().createCGImage(padded, from: padded.extent)!
        return UIImage(cgImage: cg)
    }

    private struct NoFaces: OnDeviceFaceDetector {
        func detect(_ frame: RawFrame) throws -> [CGRect] { [] }
    }

    private func detector(frame: UIImage, products: [InventoryProduct]) -> RealInventoryDetector {
        let released: ReleasedFrame? = FramePixels.rawFrame(from: frame, source: .stillPhoto).flatMap { raw in
            if case .shown(let frame) = FramePrivacyGate(detector: NoFaces()).accept(raw) {
                return frame
            }
            return nil
        }
        var sequence = 0
        return RealInventoryDetector(frameProvider: {
            sequence += 1
            guard let released else { return nil }
            return (sequence, released)
        }, productsProvider: { products }, store: ShopScope.local(UUID()).inventory())
    }

    // MARK: Identified vs counted

    @Test func recognizedLabelIsIdentifiedNotUnknown() {
        let session = CountSessionViewModel(detector: MockItemDetector())
        session.ingest(Detection(key: "sku:x", name: "Contact Solution", category: "Care",
                                 lowCount: nil, highCount: nil, confidence: 0.9, evidence: .labelRecognized))
        #expect(session.identifiedItems.map(\.id) == ["sku:x"])
        #expect(session.unknownItems.isEmpty)
        #expect(session.countedItems.isEmpty)
        #expect(session.identifiedItems[0].countText == "Count needed")
    }

    @Test func hiddenStockStaysUnknown() {
        let session = CountSessionViewModel(detector: MockItemDetector())
        session.ingest(Detection(key: "back", name: "Back stack", category: "?",
                                 lowCount: nil, highCount: nil, confidence: 0.3, evidence: .notObservable))
        #expect(session.unknownItems.map(\.id) == ["back"])
        #expect(session.identifiedItems.isEmpty)
    }

    // MARK: Catalog

    @Test func testCatalogIsStableAndMergedBySKU() {
        let first = SmithsWoodsCrossSeed.recognitionProducts(saved: [])
        let second = SmithsWoodsCrossSeed.recognitionProducts(saved: [])
        #expect(first.map(\.id) == second.map(\.id))
        #expect(first.contains { $0.name == "Pomelo" })

        let mine = InventoryProduct(name: "My Pomelo", sku: "meta-test-pomelo-001", location: "Front", quantity: 3)
        let merged = SmithsWoodsCrossSeed.recognitionProducts(saved: [mine])
        #expect(merged.filter { $0.sku.lowercased() == "meta-test-pomelo-001" }.count == 1)
        #expect(merged.first == mine)
    }

    // MARK: Real Vision path

    @Test func labelTextMatchesCatalogProduct() async throws {
        let product = try #require(contact)
        let found = try await detector(frame: textImage("Contact Solution"), products: SmithsWoodsCrossSeed.recognitionCatalog)
            .nextDetection(in: .wholeStore)
        let detection = try #require(found)
        #expect(detection.key == RealInventoryDetector.key(for: product))
        #expect(detection.lowCount == nil)
        #expect(detection.evidence == .labelRecognized)
    }

    @Test func repeatedSightingsRefineOneRow() async throws {
        let session = CountSessionViewModel(detector: MockItemDetector())
        let real = detector(frame: textImage("Contact Solution"), products: SmithsWoodsCrossSeed.recognitionCatalog)
        for _ in 0..<3 {
            if let d = try await real.nextDetection(in: .wholeStore) { session.ingest(d) }
        }
        #expect(session.identifiedItems.count == 1)
        #expect(session.identifiedItems.first?.timesSeen == 3)
    }

    @Test(.enabled(if: barcodeDetectionAvailable, "Barcode detection needs a physical device"))
    func knownBarcodeMatchesProduct() async throws {
        let product = InventoryProduct(name: "Test Soda", sku: "SODA-1", location: "Aisle", quantity: 0, barcode: "COLLECTIVE-TEST-0001")
        let found = try await detector(frame: qrImage("COLLECTIVE-TEST-0001"), products: [product]).nextDetection(in: .wholeStore)
        let detection = try #require(found)
        #expect(detection.key == RealInventoryDetector.key(for: product))
        #expect(detection.confidence > 0.95)
    }

    @Test(.enabled(if: barcodeDetectionAvailable, "Barcode detection needs a physical device"))
    func unknownBarcodeIsListedForReviewWithoutACount() async throws {
        let found = try await detector(frame: qrImage("NOT-IN-CATALOG-42"), products: []).nextDetection(in: .wholeStore)
        let detection = try #require(found)
        #expect(detection.key == "barcode:NOT-IN-CATALOG-42")
        #expect(detection.lowCount == nil)

        let session = CountSessionViewModel(detector: MockItemDetector())
        session.ingest(detection)
        #expect(session.identifiedItems.count == 1)
        #expect(session.countedItems.isEmpty)
    }

    @Test func rotatedFrameIsReadUpright() async throws {
        // Pixel data rotated a quarter turn, tagged so UIKit would display it upright.
        let upright = textImage("Contact Solution")
        let size = CGSize(width: upright.size.height, height: upright.size.width)
        let rotated = UIGraphicsImageRenderer(size: size, format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { ctx in
            ctx.cgContext.translateBy(x: size.width, y: 0)
            ctx.cgContext.rotate(by: .pi / 2)
            upright.draw(at: .zero)
        }
        let tagged = UIImage(cgImage: rotated.cgImage!, scale: 1, orientation: .left)
        let found = try await detector(frame: tagged, products: SmithsWoodsCrossSeed.recognitionCatalog).nextDetection(in: .wholeStore)
        #expect(found?.name == contact?.name)
    }

    @Test func missingReleasedFrameFailsClosed() async throws {
        let detector = RealInventoryDetector(
            frameProvider: { nil },
            productsProvider: { SmithsWoodsCrossSeed.recognitionCatalog },
            store: ShopScope.local(UUID()).inventory()
        )
        let found = try await detector.nextDetection(in: .wholeStore)
        #expect(found == nil)
    }
}
