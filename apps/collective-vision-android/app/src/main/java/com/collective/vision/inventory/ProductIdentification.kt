package com.collective.vision.inventory

/**
 * Product identification result from docs/contracts/product-identification-result-v1.md.
 * Built only from [TenantBoundCatalog]. A unique barcode or SKU hit is the only
 * `matched` result. OCR candidates always require a person. This type holds text
 * and ids, never image bytes, and it does not change stock.
 *
 * Live frames are not identified here. [liveFrameOcrAfterUnknownBarcode] stays false
 * so this code does not turn that path on. Glasses preview and still-photo OCR go
 * through FramePrivacyGate before display or text recognition. This object still
 * does not receive those frames. An earlier note said draft PR #104 owned the gate.
 */
enum class IdentificationMethod { BARCODE, OCR, MANUAL, UNMATCHED }

enum class IdentificationStatus { MATCHED, AMBIGUOUS, UNMATCHED, UNAVAILABLE }

data class DecodedBarcode(val value: String, val symbology: String)

data class IdentificationTextLine(
    val text: String,
    val x: Double,
    val y: Double,
    val width: Double,
    val height: Double,
)

data class RankedCatalogCandidate(
    val productId: String,
    val score: Double,
    val reason: String,
)

data class ProductIdentificationResult(
    val method: IdentificationMethod,
    val rawBarcodeValue: String?,
    val barcodeSymbology: String?,
    val recognizedLines: List<IdentificationTextLine>,
    val rankedCandidates: List<RankedCatalogCandidate>,
    val requiresHumanSelection: Boolean,
    val status: IdentificationStatus,
    val note: String,
) {
    val candidateProductIds: List<String> = rankedCandidates.map { it.productId }
    val methodName: String = method.name.lowercase()
    val statusName: String = status.name.lowercase()
    val retainsImageBytes: Boolean = false
}

object IdentificationCopy {
    const val BARCODE_MATCHED =
        "Matched by barcode in this business. This identifies the product only. Stock stays the same until a person confirms a count."
    const val OCR_REVIEW =
        "Label text is a suggestion, not a confirmed product. Choose a candidate or search manually."
    const val NO_CANDIDATE =
        "No catalog candidate in this business. Search or add the product manually. Nothing was added."
    const val BARCODE_MISS =
        "No catalog barcode or SKU matched in this business. Nothing was added. You can search manually, or choose a label photo to read the package text."
    const val REFUSED =
        "Select a verified business before matching the catalog. You can still search and count manually."
    const val OCR_FAILED =
        "Label reading failed. You can still search or enter the product manually."
    const val NO_LABEL_TEXT =
        "No readable label text found. Try a clearer still photo, or search manually."
    const val LIVE_DISABLED =
        "Live camera identification is off until a privacy-released frame is available. Use a still photo."
}

object BarcodeSymbologyNormalizer {
    private val keys = listOf(
        "microqr", "datamatrix", "code128", "code93", "code39", "pdf417",
        "codabar", "itf14", "ean13", "upca", "upce", "ean8", "aztec", "qr", "itf",
    )

    fun normalize(raw: String): String {
        val compact = raw.lowercase().filter { it.isLetterOrDigit() }
        if (compact.isEmpty()) return "unknown"
        for (key in keys) {
            if (compact == key || compact.endsWith(key)) {
                return when (key) {
                    "itf14" -> "itf"
                    "microqr" -> "qr"
                    else -> key
                }
            }
        }
        if ("datamatrix" in compact) return "datamatrix"
        if ("qr" in compact) return "qr"
        return "unknown"
    }
}

object ProductIdentification {
    /**
     * RealInventoryDetector still returns on an unknown live-frame barcode without OCR.
     * Live-frame identification stays off. Still photos continue to OCR only after
     * FramePrivacyGate releases the image, and only when the barcode is not a unique hit.
     * An earlier sentence said face blur was not on main. That is no longer true for
     * the glasses preview and the label photo. Live identification is still disabled.
     */
    const val liveFrameOcrAfterUnknownBarcode: Boolean = false

    fun shouldReadLabels(match: BarcodeCatalogMatch, liveFrame: Boolean): Boolean {
        if (liveFrame) return false
        if (match.refused || match.productId != null) return false
        return true
    }

    fun shouldContinueToOcr(result: ProductIdentificationResult): Boolean {
        return result.status == IdentificationStatus.UNMATCHED
    }

    fun identify(
        catalog: TenantBoundCatalog,
        context: TenantContext?,
        barcode: DecodedBarcode?,
        labelLines: List<IdentificationTextLine>?,
        ocrFailed: Boolean,
    ): ProductIdentificationResult {
        val tenantId = context?.tenantId ?: NIL_TENANT
        val code = barcode?.value?.trim().orEmpty()
        val symbology = barcode?.symbology?.let(BarcodeSymbologyNormalizer::normalize)
        val lines = labelLines.orEmpty()
        if (context == null || context.tenantId != tenantId) {
            catalog.matchBarcode(rawValue = code, tenantId = tenantId, context = context)
            return unavailable(code, symbology, lines, IdentificationCopy.REFUSED)
        }
        val barcodeMatch = if (code.isEmpty()) {
            BarcodeCatalogMatch(productId = null, refused = false)
        } else {
            val retail = (symbology == "ean13" && code.length == 13) ||
                (symbology == "upca" && code.length == 12) || (symbology == "itf" && code.length == 14)
            catalog.matchDecoded(code, retail, tenantId, context)
        }
        if (barcodeMatch.refused) return unavailable(code, symbology, lines, IdentificationCopy.REFUSED)
        barcodeMatch.productId?.let { productId ->
            return matched(productId, code, symbology, lines)
        }
        if (ocrFailed) return unavailable(code, symbology, lines, IdentificationCopy.OCR_FAILED)
        if (labelLines == null) {
            return unmatched(code, symbology, lines, IdentificationCopy.BARCODE_MISS)
        }
        val labelMatch = catalog.matchLabelLines(lines.map { it.text }, tenantId, context)
        if (labelMatch.refused) return unavailable(code, symbology, lines, IdentificationCopy.REFUSED)
        if (labelMatch.candidates.isEmpty()) {
            val note = if (lines.isEmpty()) IdentificationCopy.NO_LABEL_TEXT else IdentificationCopy.NO_CANDIDATE
            return unmatched(code, symbology, lines, note)
        }
        return ProductIdentificationResult(
            method = IdentificationMethod.OCR,
            rawBarcodeValue = code.ifEmpty { null },
            barcodeSymbology = if (code.isEmpty()) null else symbology,
            recognizedLines = lines,
            rankedCandidates = labelMatch.candidates.map {
                RankedCatalogCandidate(
                    productId = it.productId,
                    score = it.score,
                    reason = "Label text suggestion. A person must choose.",
                )
            },
            requiresHumanSelection = true,
            status = IdentificationStatus.AMBIGUOUS,
            note = IdentificationCopy.OCR_REVIEW,
        )
    }

    fun liveFrameDisabled(): ProductIdentificationResult {
        check(!liveFrameOcrAfterUnknownBarcode)
        return unavailable(code = "", symbology = null, lines = emptyList(), note = IdentificationCopy.LIVE_DISABLED)
    }

    /** Identification never posts stock. Callers that want a new snapshot get the same one back. */
    fun stateAfterIdentification(state: InventoryState): InventoryState = state

    private fun matched(
        productId: String,
        code: String,
        symbology: String?,
        lines: List<IdentificationTextLine>,
    ) = ProductIdentificationResult(
        method = IdentificationMethod.BARCODE,
        rawBarcodeValue = code.ifEmpty { null },
        barcodeSymbology = symbology,
        recognizedLines = lines,
        rankedCandidates = listOf(
            RankedCatalogCandidate(
                productId = productId,
                score = 1.0,
                reason = "Unique barcode or SKU in this business.",
            ),
        ),
        requiresHumanSelection = false,
        status = IdentificationStatus.MATCHED,
        note = IdentificationCopy.BARCODE_MATCHED,
    )

    private fun unmatched(
        code: String,
        symbology: String?,
        lines: List<IdentificationTextLine>,
        note: String,
    ) = ProductIdentificationResult(
        method = IdentificationMethod.UNMATCHED,
        rawBarcodeValue = code.ifEmpty { null },
        barcodeSymbology = if (code.isEmpty()) null else symbology,
        recognizedLines = lines,
        rankedCandidates = emptyList(),
        requiresHumanSelection = true,
        status = IdentificationStatus.UNMATCHED,
        note = note,
    )

    private fun unavailable(
        code: String,
        symbology: String?,
        lines: List<IdentificationTextLine>,
        note: String,
    ) = ProductIdentificationResult(
        method = IdentificationMethod.UNMATCHED,
        rawBarcodeValue = code.ifEmpty { null },
        barcodeSymbology = if (code.isEmpty()) null else symbology,
        recognizedLines = lines,
        rankedCandidates = emptyList(),
        requiresHumanSelection = true,
        status = IdentificationStatus.UNAVAILABLE,
        note = note,
    )

    private const val NIL_TENANT = "00000000-0000-0000-0000-000000000000"
}

data class ReviewChoice(val title: String, val productId: String?)

data class ReviewPresentation(
    val title: String,
    val message: String,
    val choices: List<ReviewChoice>,
)

fun reviewPresentation(
    result: ProductIdentificationResult,
    names: Map<String, String>,
): ReviewPresentation {
    val lines = result.recognizedLines.joinToString("\n") { line ->
        "%s · box %.2f, %.2f, %.2f, %.2f".format(line.text, line.x, line.y, line.width, line.height)
    }
    val barcode = result.rawBarcodeValue?.let { code ->
        "Barcode $code · ${result.barcodeSymbology ?: "unknown"}"
    }
    val message = listOf(result.note, barcode, lines).filter { !it.isNullOrBlank() }.joinToString("\n")
    val choices = when {
        result.status == IdentificationStatus.MATCHED ->
            listOf(ReviewChoice("Close", null))
        result.method == IdentificationMethod.OCR && result.rankedCandidates.isNotEmpty() ->
            result.rankedCandidates.map { candidate ->
                val name = names[candidate.productId] ?: candidate.productId
                ReviewChoice("Use $name (${percent(candidate.score)} suggestion)", candidate.productId)
            } + ReviewChoice("None of these — search manually", null)
        else -> listOf(ReviewChoice("Search manually", null))
    }
    val title = when (result.status) {
        IdentificationStatus.MATCHED -> "Barcode match"
        IdentificationStatus.AMBIGUOUS -> "Choose a product"
        IdentificationStatus.UNAVAILABLE -> "Catalog matching unavailable"
        IdentificationStatus.UNMATCHED -> "No catalog match"
    }
    return ReviewPresentation(title, message, choices)
}

fun percent(score: Double): String = "${(score * 100).toInt()}%"

sealed class IdentificationPick {
    data object Pending : IdentificationPick()
    data class Picked(val productId: String) : IdentificationPick()
    data object Rejected : IdentificationPick()
}

data class IdentificationReview(
    val result: ProductIdentificationResult,
    val choice: IdentificationPick = IdentificationPick.Pending,
) {
    /** A person may pick only an OCR candidate. That pick does not mark the result matched. */
    fun pick(productId: String): IdentificationReview {
        if (result.method != IdentificationMethod.OCR) return this
        if (result.status == IdentificationStatus.MATCHED) return this
        if (productId !in result.candidateProductIds) return this
        return copy(choice = IdentificationPick.Picked(productId))
    }

    fun reject(): IdentificationReview = copy(choice = IdentificationPick.Rejected)
}

/**
 * Disabled live-frame hook. It does not construct a ReleasedFrame and it does not
 * open a catalog. FramePrivacyGate now releases glasses preview frames and label
 * photos, and this hook still does not consume them. An earlier note named draft
 * PR #104 as the future source. Calling this must not turn a live scanner on.
 */
object DisabledLiveFrameIdentification {
    const val ENABLED: Boolean = false

    fun identify(): ProductIdentificationResult {
        check(!ENABLED)
        return ProductIdentification.liveFrameDisabled()
    }
}
