import Foundation
import Testing
import UIKit
@testable import CollectiveVision

@MainActor struct ProductRegistrationTests {
    @Test func rememberedWithReferenceAndNoStockChange() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("catalog.json")
        let store = InventoryStore(fileURL: url)
        let original = InventoryProduct(name: "Tea", sku: "old", location: "Shelf", quantity: 8)
        try store.save([original])
        let data = Data([1, 2, 3, 4])
        let bottle = try store.register(name: " Spring Water ", code: "00123", location: "Front",
                                        unit: "bottle", notes: "Blue cap", fingerprint: data)
        let reopened = InventoryStore(fileURL: url)
        let snapshot = try #require(try reopened.loadSnapshot())
        #expect(snapshot.products == [original, bottle])
        #expect(snapshot.movements.isEmpty)
        #expect(bottle.quantity == 0 && bottle.barcode == "00123")
        let path = reopened.referenceFolder(for: bottle.id)
        let text = try String(contentsOf: path.appendingPathComponent("product.txt"), encoding: .utf8)
        #expect(text.contains(bottle.id.uuidString) && text.contains("Blue cap") && text.contains("1 unit = 1 bottle"))
        #expect(try Data(contentsOf: path.appendingPathComponent("vision-v2.bin")) == data)
        for code in ["00123", " old "] {
            #expect(throws: RegistrationError.self) {
                try reopened.register(name: "Second", code: code, location: "Front", unit: "bottle", notes: "", fingerprint: nil)
            }
        }
        #expect(try reopened.load() == [original, bottle])
    }

    @Test func invalidNameAndOptionalFingerprint() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = InventoryStore(fileURL: folder.appendingPathComponent("catalog.json"))
        #expect(throws: RegistrationError.self) {
            try store.register(name: " ", code: "01", location: "Shelf", unit: "can", notes: "", fingerprint: nil)
        }
        let saved = try store.register(name: "Juice", code: "01", location: "Shelf", unit: "can", notes: "", fingerprint: nil)
        #expect(try store.load()?.first?.id == saved.id)
        #expect(!FileManager.default.fileExists(atPath: store.referenceFolder(for: saved.id).appendingPathComponent("vision-v2.bin").path))
    }

    @Test func enrollmentCropRejectsMissingInvalidAndOversizedRegions() throws {
        let frame = syntheticFrame()
        let pixels = try #require(frame.cgImage)
        let small = NormalizedBoundingBox(x: 0.25, y: 0.25, width: 0.5, height: 0.5)
        let outside = NormalizedBoundingBox(x: 0.9, y: 0.25, width: 0.5, height: 0.5)
        let full = NormalizedBoundingBox(x: 0, y: 0, width: 1, height: 1)
        let crop = UIImage(cgImage: try #require(pixels.cropping(to: CGRect(x: 16, y: 16, width: 32, height: 32))))

        #expect(ProductAppearance.enrollmentCrop(crop, in: pixels, region: nil) == nil)
        #expect(ProductAppearance.enrollmentCrop(crop, in: pixels, region: outside) == nil)
        #expect(ProductAppearance.enrollmentCrop(crop, in: pixels, region: full) == nil)
        #expect(ProductAppearance.enrollmentCrop(nil, in: pixels, region: small) == nil)
        #expect(ProductAppearance.enrollmentCrop(frame, in: pixels, region: small) == nil)
        #expect(ProductAppearance.enrollmentCrop(crop, in: pixels, region: small) != nil)
    }

    @Test func missingCropDoesNotWriteFingerprintButAllowsManualRegistration() async throws {
        let frame = syntheticFrame()
        let draft = try await ProductAppearance.draft(for: frame, region: nil)
        #expect(draft.fingerprint == nil)
        let wholeFrame = NormalizedBoundingBox(x: 0, y: 0, width: 1, height: 1)
        let oversized = try await ProductAppearance.draft(for: frame, region: wholeFrame)
        #expect(oversized.fingerprint == nil)

        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = InventoryStore(fileURL: folder.appendingPathComponent("catalog.json"))
        let saved = try store.register(name: "Juice", code: "01", location: "Shelf",
                                       unit: "can", notes: "", fingerprint: draft.fingerprint)
        #expect(try store.load()?.first?.id == saved.id)
        #expect(!FileManager.default.fileExists(atPath: store.referenceFolder(for: saved.id)
            .appendingPathComponent("vision-v2.bin").path))
    }

    private func syntheticFrame() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64), format: format).image { context in
            context.cgContext.setFillColor(UIColor.blue.cgColor)
            context.cgContext.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
        }
    }
}
