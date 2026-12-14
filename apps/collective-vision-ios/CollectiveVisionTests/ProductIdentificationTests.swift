import Foundation
import Testing
@testable import CollectiveVision

@Suite("Product identification result")
struct ProductIdentificationTests {
    private let tenant = UUID(uuidString: "11111111-1111-4111-8111-111111111111")!
    private let user = UUID(uuidString: "33333333-3333-4333-8333-333333333333")!
    private let soda = UUID(uuidString: "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAA1")!
    private let water = UUID(uuidString: "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAA3")!

    private var context: TenantContext {
        TenantContext(userId: user, tenantId: tenant, role: .staff)
    }

    @Test func refusedContextIsUnavailableWithNoCandidates() {
        let spy = SpyCatalog()
        let result = ProductIdentification.identify(
            catalog: spy, context: nil, barcode: DecodedBarcode(value: "111", symbology: "EAN-13"),
            labelLines: nil, ocrFailed: false
        )
        #expect(result.status == .unavailable)
        #expect(result.candidateProductIds.isEmpty)
        #expect(result.requiresHumanSelection)
        #expect(spy.barcodeCalls == 1)
        #expect(spy.labelCalls == 0)
        #expect(!result.retainsImageBytes)
        #expect(result.note == IdentificationCopy.refused)
    }

    @Test func uniqueBarcodeIsTheOnlyAutomaticMatch() {
        let spy = SpyCatalog()
        spy.barcodeProductId = soda
        let result = ProductIdentification.identify(
            catalog: spy, context: context,
            barcode: DecodedBarcode(value: "111", symbology: "VNBarcodeSymbologyEAN13"),
            labelLines: nil, ocrFailed: false
        )
        #expect(result.method == .barcode)
        #expect(result.status == .matched)
        #expect(!result.requiresHumanSelection)
        #expect(result.candidateProductIds == [soda.uuidString.lowercased()])
        #expect(result.rankedCandidates.first?.score == 1)
        #expect(result.barcodeSymbology == "ean13")
        #expect(result.rawBarcodeValue == "111")
        #expect(spy.labelCalls == 0)
        #expect(!ProductIdentification.shouldContinueToOcr(result))
    }

    @Test func ocrCandidatesAreRankedAndNeverMatched() {
        let spy = SpyCatalog()
        spy.labelCandidates = [
            LabelCatalogCandidate(productId: water, score: 0.92),
            LabelCatalogCandidate(productId: soda, score: 0.53),
        ]
        let lines = [IdentificationTextLine(text: "Sparkling Water", x: 0.1, y: 0.2, width: 0.3, height: 0.05)]
        let result = ProductIdentification.identify(
            catalog: spy, context: context, barcode: DecodedBarcode(value: "missing", symbology: "qr"),
            labelLines: lines, ocrFailed: false
        )
        #expect(result.method == .ocr)
        #expect(result.status == .ambiguous)
        #expect(result.requiresHumanSelection)
        #expect(result.candidateProductIds == [water.uuidString.lowercased(), soda.uuidString.lowercased()])
        #expect(result.rankedCandidates.allSatisfy { $0.score < 1 })
        let names = [water.uuidString.lowercased(): "Sparkling Water", soda.uuidString.lowercased(): "Test Soda"]
        let review = reviewPresentation(result: result, names: names)
        #expect(review.title == "Choose a product")
        #expect(review.message.contains("box 0.10, 0.20, 0.30, 0.05"))
        #expect(review.choices.first?.productId == water.uuidString.lowercased())
        #expect(review.choices.last?.productId == nil)
        var picked = IdentificationReview(result: result)
        // #expect cannot call a mutating method on its captured copy, so call it first.
        let pickedAccepted = picked.pick(water.uuidString.lowercased())
        #expect(pickedAccepted)
        #expect(picked.result.status == .ambiguous)
        var missed = IdentificationReview(result: result)
        let missedAccepted = missed.pick("not-a-candidate")
        #expect(!missedAccepted)
    }

    @Test func singleOcrCandidateStillNeedsAPerson() {
        let spy = SpyCatalog()
        spy.labelCandidates = [LabelCatalogCandidate(productId: water, score: 0.92)]
        let result = ProductIdentification.identify(
            catalog: spy, context: context, barcode: nil,
            labelLines: [IdentificationTextLine(text: "Sparkling Water", x: 0, y: 0, width: 1, height: 0.1)],
            ocrFailed: false
        )
        #expect(result.method == .ocr)
        #expect(result.status == .ambiguous)
        #expect(result.requiresHumanSelection)
        #expect(result.candidateProductIds == [water.uuidString.lowercased()])
    }

    @Test func failureFallbacksLeaveManualSearchAndDoNotMatch() {
        let spy = SpyCatalog()
        let unknown = ProductIdentification.identify(
            catalog: spy, context: context, barcode: DecodedBarcode(value: "404", symbology: "code128"),
            labelLines: nil, ocrFailed: false
        )
        #expect(unknown.status == .unmatched)
        #expect(unknown.candidateProductIds.isEmpty)
        #expect(spy.labelCalls == 0)
        #expect(reviewPresentation(result: unknown, names: [:]).title == "No catalog match")
        #expect(ProductIdentification.shouldContinueToOcr(unknown))

        let failed = ProductIdentification.identify(
            catalog: spy, context: context, barcode: DecodedBarcode(value: "404", symbology: "code128"),
            labelLines: nil, ocrFailed: true
        )
        #expect(failed.status == .unavailable)
        #expect(failed.note == IdentificationCopy.ocrFailed)
        #expect(spy.labelCalls == 0)

        let emptyOcr = ProductIdentification.identify(
            catalog: spy, context: context, barcode: nil, labelLines: [], ocrFailed: false
        )
        #expect(emptyOcr.status == .unmatched)
        #expect(emptyOcr.note == IdentificationCopy.noLabelText)
        #expect(spy.labelCalls == 1)

        #expect(!ProductIdentification.shouldReadLabels(BarcodeCatalogMatch(productId: soda, refused: false), liveFrame: false))
        #expect(!ProductIdentification.shouldReadLabels(BarcodeCatalogMatch(productId: nil, refused: true), liveFrame: false))
        #expect(!ProductIdentification.shouldReadLabels(BarcodeCatalogMatch(productId: nil, refused: false), liveFrame: true))
        #expect(ProductIdentification.shouldReadLabels(BarcodeCatalogMatch(productId: nil, refused: false), liveFrame: false))
        #expect(!ProductIdentification.liveFrameOcrAfterUnknownBarcode)
    }

    @Test func liveHookIsDisabled() {
        let live = DisabledLiveFrameIdentification.identify()
        #expect(!DisabledLiveFrameIdentification.enabled)
        #expect(live.status == .unavailable)
        #expect(live.candidateProductIds.isEmpty)
        #expect(live.note == IdentificationCopy.liveDisabled)
    }

    @Test func symbologyNamesAreNormalized() {
        #expect(BarcodeSymbologyNormalizer.normalize("VNBarcodeSymbologyEAN13") == "ean13")
        #expect(BarcodeSymbologyNormalizer.normalize("EAN-13") == "ean13")
        #expect(BarcodeSymbologyNormalizer.normalize("UPC-A") == "upca")
        #expect(BarcodeSymbologyNormalizer.normalize("org.iso.QRCode") == "qr")
        #expect(BarcodeSymbologyNormalizer.normalize("Code128") == "code128")
        #expect(BarcodeSymbologyNormalizer.normalize(" ") == "unknown")
    }

    @Test func rejectDoesNotAcceptAnOcrCandidateAsMatched() {
        let result = ProductIdentificationResult(
            method: .ocr, rawBarcodeValue: nil, barcodeSymbology: nil, recognizedLines: [],
            rankedCandidates: [RankedCatalogCandidate(productId: water.uuidString.lowercased(), score: 0.9, reason: "suggestion")],
            requiresHumanSelection: true, status: .ambiguous, note: IdentificationCopy.ocrReview
        )
        var rejected = IdentificationReview(result: result)
        rejected.reject()
        #expect(rejected.choice == .rejected)
        #expect(rejected.result.status == .ambiguous)
        var barcode = IdentificationReview(result: ProductIdentificationResult(
            method: .barcode, rawBarcodeValue: "111", barcodeSymbology: "ean13", recognizedLines: [],
            rankedCandidates: [RankedCatalogCandidate(productId: water.uuidString.lowercased(), score: 1, reason: "barcode")],
            requiresHumanSelection: false, status: .matched, note: IdentificationCopy.barcodeMatched
        ))
        let barcodeAccepted = barcode.pick(water.uuidString.lowercased())
        #expect(!barcodeAccepted)
    }
}

private final class SpyCatalog: TenantBoundCatalog, @unchecked Sendable {
    var barcodeCalls = 0
    var labelCalls = 0
    var barcodeProductId: UUID?
    var labelCandidates: [LabelCatalogCandidate] = []

    func matchBarcode(rawValue: String, tenantId: UUID, context: TenantContext?) -> BarcodeCatalogMatch {
        barcodeCalls += 1
        return BarcodeCatalogMatch(productId: barcodeProductId, refused: false)
    }

    func matchLabelLines(lines: [String], tenantId: UUID, context: TenantContext?) -> LabelCatalogMatch {
        labelCalls += 1
        return LabelCatalogMatch(candidates: labelCandidates, refused: false)
    }
}
