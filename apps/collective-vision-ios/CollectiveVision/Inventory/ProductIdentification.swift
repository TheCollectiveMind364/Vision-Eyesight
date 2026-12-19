import Foundation

/// Product identification result from `docs/contracts/product-identification-result-v1.md`.
/// Built only from `TenantBoundCatalog`. A unique barcode or SKU hit is the only
/// `matched` result. OCR candidates always require a person. The result holds text
/// and ids, never image bytes, and it does not change stock.
///
/// Live frames are not identified here. PR #104 owns the default-off live scanner
/// flag and `FramePrivacyGate`. `liveFrameOcrAfterUnknownBarcode` stays false.

enum IdentificationMethod: String, Equatable, Sendable {
    case barcode, ocr, manual, unmatched
}

enum IdentificationStatus: String, Equatable, Sendable {
    case matched, ambiguous, unmatched, unavailable
}

struct DecodedBarcode: Equatable, Sendable {
    var value: String
    var symbology: String
}

struct IdentificationTextLine: Equatable, Sendable {
    var text: String
    var x: Double
    var y: Double
    var width: Double
    var height: Double
}

struct RankedCatalogCandidate: Equatable, Sendable, Identifiable {
    var productId: String
    var score: Double
    var reason: String
    var id: String { productId }
}

struct ProductIdentificationResult: Equatable, Sendable {
    var method: IdentificationMethod
    var rawBarcodeValue: String?
    var barcodeSymbology: String?
    var recognizedLines: [IdentificationTextLine]
    var rankedCandidates: [RankedCatalogCandidate]
    var requiresHumanSelection: Bool
    var status: IdentificationStatus
    var note: String

    var candidateProductIds: [String] { rankedCandidates.map(\.productId) }
    var retainsImageBytes: Bool { false }
}

enum IdentificationCopy {
    static let barcodeMatched = "Matched by barcode in this business. This identifies the product only. Stock stays the same until a person confirms a count."
    static let ocrReview = "Label text is a suggestion, not a confirmed product. Choose a candidate or search manually."
    static let noCandidate = "No catalog candidate in this business. Search or add the product manually. Nothing was added."
    static let barcodeMiss = "No catalog barcode or SKU matched in this business. Nothing was added. You can search manually, or choose a label photo to read the package text."
    static let refused = "Select a verified business before matching the catalog. You can still search and count manually."
    static let ocrFailed = "Label reading failed. You can still search or enter the product manually."
    static let noLabelText = "No readable label text found. Try a clearer still photo, or search manually."
    static let liveDisabled = "Live camera identification is off until a privacy-released frame is available. Use a still photo."
}

enum BarcodeSymbologyNormalizer {
    private static let keys = [
        "microqr", "datamatrix", "code128", "code93", "code39", "pdf417",
        "codabar", "itf14", "ean13", "upca", "upce", "ean8", "aztec", "qr", "itf",
    ]

    static func normalize(_ raw: String) -> String {
        let compact = raw.lowercased().filter { $0.isLetter || $0.isNumber }
        guard !compact.isEmpty else { return "unknown" }
        for key in keys where compact == key || compact.hasSuffix(key) {
            if key == "itf14" { return "itf" }
            if key == "microqr" { return "qr" }
            return key
        }
        if compact.contains("datamatrix") { return "datamatrix" }
        if compact.contains("qr") { return "qr" }
        return "unknown"
    }
}

enum ProductIdentification {
    /// `RealInventoryDetector` still stops a live frame on an unknown barcode.
    /// That path stays as it is. Still photos continue to label text.
    static let liveFrameOcrAfterUnknownBarcode = false

    static func shouldReadLabels(_ match: BarcodeCatalogMatch, liveFrame: Bool) -> Bool {
        if liveFrame { return false }
        if match.refused || match.productId != nil { return false }
        return true
    }

    static func shouldContinueToOcr(_ result: ProductIdentificationResult) -> Bool {
        result.status == .unmatched
    }

    static func identify(
        catalog: any TenantBoundCatalog,
        context: TenantContext?,
        barcode: DecodedBarcode?,
        labelLines: [IdentificationTextLine]?,
        ocrFailed: Bool
    ) -> ProductIdentificationResult {
        let code = barcode?.value.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let symbology = barcode.map { BarcodeSymbologyNormalizer.normalize($0.symbology) }
        let lines = labelLines ?? []
        guard let context else {
            _ = catalog.matchBarcode(rawValue: code, tenantId: nilTenant, context: nil)
            return unavailable(code: code, symbology: symbology, lines: lines, note: IdentificationCopy.refused)
        }
        let tenantId = context.tenantId
        let retail = (symbology == "ean13" && code.utf8.count == 13) ||
            (symbology == "upca" && code.utf8.count == 12) || (symbology == "itf" && code.utf8.count == 14)
        let barcodeMatch = code.isEmpty
            ? BarcodeCatalogMatch(productId: nil, refused: false)
            : catalog.matchDecoded(code, retail: retail, tenantId: tenantId, context: context)
        if barcodeMatch.refused {
            return unavailable(code: code, symbology: symbology, lines: lines, note: IdentificationCopy.refused)
        }
        if let productId = barcodeMatch.productId {
            return matched(productId: productId, code: code, symbology: symbology, lines: lines)
        }
        if ocrFailed {
            return unavailable(code: code, symbology: symbology, lines: lines, note: IdentificationCopy.ocrFailed)
        }
        guard let labelLines else {
            return unmatched(code: code, symbology: symbology, lines: lines, note: IdentificationCopy.barcodeMiss)
        }
        let labelMatch = catalog.matchLabelLines(lines: labelLines.map(\.text), tenantId: tenantId, context: context)
        if labelMatch.refused {
            return unavailable(code: code, symbology: symbology, lines: lines, note: IdentificationCopy.refused)
        }
        guard !labelMatch.candidates.isEmpty else {
            let note = lines.isEmpty ? IdentificationCopy.noLabelText : IdentificationCopy.noCandidate
            return unmatched(code: code, symbology: symbology, lines: lines, note: note)
        }
        return ProductIdentificationResult(
            method: .ocr,
            rawBarcodeValue: code.isEmpty ? nil : code,
            barcodeSymbology: code.isEmpty ? nil : symbology,
            recognizedLines: lines,
            rankedCandidates: labelMatch.candidates.map {
                RankedCatalogCandidate(
                    productId: $0.productId.uuidString.lowercased(),
                    score: $0.score,
                    reason: "Label text suggestion. A person must choose."
                )
            },
            requiresHumanSelection: true,
            status: .ambiguous,
            note: IdentificationCopy.ocrReview
        )
    }

    static func liveFrameDisabled() -> ProductIdentificationResult {
        unavailable(code: "", symbology: nil, lines: [], note: IdentificationCopy.liveDisabled)
    }

    private static let nilTenant = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!

    private static func matched(productId: UUID, code: String, symbology: String?, lines: [IdentificationTextLine]) -> ProductIdentificationResult {
        ProductIdentificationResult(
            method: .barcode,
            rawBarcodeValue: code.isEmpty ? nil : code,
            barcodeSymbology: symbology,
            recognizedLines: lines,
            rankedCandidates: [
                RankedCatalogCandidate(
                    productId: productId.uuidString.lowercased(),
                    score: 1,
                    reason: "Unique barcode or SKU in this business."
                ),
            ],
            requiresHumanSelection: false,
            status: .matched,
            note: IdentificationCopy.barcodeMatched
        )
    }

    private static func unmatched(code: String, symbology: String?, lines: [IdentificationTextLine], note: String) -> ProductIdentificationResult {
        ProductIdentificationResult(
            method: .unmatched,
            rawBarcodeValue: code.isEmpty ? nil : code,
            barcodeSymbology: code.isEmpty ? nil : symbology,
            recognizedLines: lines,
            rankedCandidates: [],
            requiresHumanSelection: true,
            status: .unmatched,
            note: note
        )
    }

    private static func unavailable(code: String, symbology: String?, lines: [IdentificationTextLine], note: String) -> ProductIdentificationResult {
        ProductIdentificationResult(
            method: .unmatched,
            rawBarcodeValue: code.isEmpty ? nil : code,
            barcodeSymbology: code.isEmpty ? nil : symbology,
            recognizedLines: lines,
            rankedCandidates: [],
            requiresHumanSelection: true,
            status: .unavailable,
            note: note
        )
    }
}

struct ReviewChoice: Equatable, Sendable, Identifiable {
    var title: String
    var productId: String?
    var id: String { productId ?? title }
}

struct ReviewPresentation: Equatable, Sendable {
    var title: String
    var message: String
    var choices: [ReviewChoice]
}

func reviewPresentation(result: ProductIdentificationResult, names: [String: String]) -> ReviewPresentation {
    let lines = result.recognizedLines.map { line in
        String(format: "%@ · box %.2f, %.2f, %.2f, %.2f", line.text, line.x, line.y, line.width, line.height)
    }.joined(separator: "\n")
    let barcode = result.rawBarcodeValue.map { "Barcode \($0) · \(result.barcodeSymbology ?? "unknown")" } ?? ""
    let message = [result.note, barcode, lines].filter { !$0.isEmpty }.joined(separator: "\n")
    let choices: [ReviewChoice]
    if result.status == .matched {
        choices = [ReviewChoice(title: "Close", productId: nil)]
    } else if result.method == .ocr && !result.rankedCandidates.isEmpty {
        choices = result.rankedCandidates.map { candidate in
            let name = names[candidate.productId] ?? candidate.productId
            return ReviewChoice(title: "Use \(name) (\(percent(candidate.score)) suggestion)", productId: candidate.productId)
        } + [ReviewChoice(title: "None of these — search manually", productId: nil)]
    } else {
        choices = [ReviewChoice(title: "Search manually", productId: nil)]
    }
    let title: String
    switch result.status {
    case .matched: title = "Barcode match"
    case .ambiguous: title = "Choose a product"
    case .unavailable: title = "Catalog matching unavailable"
    case .unmatched: title = "No catalog match"
    }
    return ReviewPresentation(title: title, message: message, choices: choices)
}

func percent(_ score: Double) -> String { "\(Int((score * 100).rounded(.down)))%" }

enum IdentificationPick: Equatable, Sendable {
    case pending
    case picked(String)
    case rejected
}

struct IdentificationReview: Equatable, Sendable {
    var result: ProductIdentificationResult
    var choice: IdentificationPick = .pending

    /// A person may pick only an OCR candidate. The result stays ambiguous.
    mutating func pick(_ productId: String) -> Bool {
        guard result.method == .ocr, result.status != .matched, result.candidateProductIds.contains(productId) else {
            return false
        }
        choice = .picked(productId)
        return true
    }

    mutating func reject() {
        choice = .rejected
    }
}

/// Disabled live-frame hook. It does not build a ReleasedFrame and does not open a catalog.
/// PR #104's FramePrivacyGate is the future source of a released frame.
enum DisabledLiveFrameIdentification {
    static let enabled = false

    static func identify() -> ProductIdentificationResult {
        ProductIdentification.liveFrameDisabled()
    }
}
