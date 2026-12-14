package com.collective.vision.inventory

/**
 * Android review state for issue #68. Mirrors the identification part of iOS
 * `InventoryScreenModel` in draft PR #112: present a result, let a person pick an
 * OCR candidate or reject the list, and fall back to manual search.
 *
 * This class holds text and product ids only. It has no image, no file writer and
 * no [InventoryState], so nothing here can change stock. A pick only fills the
 * search field and a message; the existing confirm step still records any count.
 */
class IdentificationReviewModel(
    var catalog: TenantBoundCatalog,
) {
    var identification: ProductIdentificationResult? = null
        private set
    var names: Map<String, String> = emptyMap()
        private set
    var choice: IdentificationPick = IdentificationPick.Pending
        private set
    var selectedProductId: String? = null
        private set
    /** Text the screen should put in the search field, or null to leave it alone. */
    var searchSuggestion: String? = null
        private set
    var confirmation: String? = null
        private set
    var error: String? = null
        private set

    val isShowing: Boolean get() = identification != null

    /**
     * A barcode value the existing Play services scanner already decoded. The app
     * receives no frame there, so label OCR does not run from this path.
     */
    fun acceptScannedBarcode(code: String, symbology: String, context: TenantContext?): ProductIdentificationResult? {
        val normalized = code.trim()
        if (normalized.isEmpty()) {
            identification = null
            selectedProductId = null
            searchSuggestion = null
            confirmation = null
            error = "The scanner did not return a usable barcode. Search for the product manually."
            return null
        }
        val result = ProductIdentification.identify(
            catalog = catalog,
            context = context,
            barcode = DecodedBarcode(value = normalized, symbology = symbology),
            labelLines = null,
            ocrFailed = false,
        )
        present(result, context)
        return result
    }

    /**
     * Label lines from still-photo OCR. The photo passes through FramePrivacyGate
     * before text recognition and is not kept. No barcode is read from the still
     * photo. An earlier note said that barcode step waited on draft PR #104. This
     * change does not add it. `lines == null` with [ocrFailed] means reading failed.
     */
    fun acceptStillPhotoLabel(
        lines: List<IdentificationTextLine>?,
        ocrFailed: Boolean,
        context: TenantContext?,
    ): ProductIdentificationResult {
        val result = ProductIdentification.identify(
            catalog = catalog,
            context = context,
            barcode = null,
            labelLines = if (ocrFailed) null else lines.orEmpty(),
            ocrFailed = ocrFailed,
        )
        present(result, context)
        return result
    }

    fun present(result: ProductIdentificationResult, context: TenantContext?) {
        identification = result
        choice = IdentificationPick.Pending
        names = if (context != null && result.status != IdentificationStatus.UNAVAILABLE) {
            (catalog as? FileTenantBoundCatalog)?.productLabels(context.tenantId, context).orEmpty()
        } else {
            emptyMap()
        }
        when (result.status) {
            IdentificationStatus.MATCHED -> {
                val id = result.candidateProductIds.firstOrNull()
                selectedProductId = id
                searchSuggestion = id?.let { names[it] } ?: result.rawBarcodeValue
                confirmation = result.note
                error = null
            }
            IdentificationStatus.UNAVAILABLE -> {
                selectedProductId = null
                searchSuggestion = result.rawBarcodeValue
                confirmation = null
                error = result.note
            }
            IdentificationStatus.AMBIGUOUS, IdentificationStatus.UNMATCHED -> {
                selectedProductId = null
                searchSuggestion = result.rawBarcodeValue
                confirmation = result.note
                error = null
            }
        }
    }

    fun presentation(): ReviewPresentation? = identification?.let { reviewPresentation(it, names) }

    /** A person picks one OCR candidate. The result stays ambiguous; only the choice is recorded. */
    fun pick(productId: String): Boolean {
        val result = identification ?: return false
        val review = IdentificationReview(result, choice).pick(productId)
        if (review.choice != IdentificationPick.Picked(productId)) return false
        choice = review.choice
        selectedProductId = productId
        val name = names[productId] ?: productId
        searchSuggestion = name
        confirmation = "You selected $name from label text. Stock is unchanged until you confirm a count."
        error = null
        return true
    }

    /** "None of these": no candidate is kept and the person searches manually. */
    fun reject() {
        val result = identification ?: return
        choice = IdentificationReview(result, choice).reject().choice
        selectedProductId = null
        searchSuggestion = null
        confirmation = "No candidate selected. Search or enter the product manually. Stock is unchanged."
        error = null
    }

    /** Close the review and keep manual search and manual count as they are. */
    fun dismiss() {
        identification = null
        names = emptyMap()
        choice = IdentificationPick.Pending
        selectedProductId = null
        searchSuggestion = null
    }

    /** The screen applied [searchSuggestion]; do not apply it again on the next render. */
    fun consumeSearchSuggestion(): String? {
        val value = searchSuggestion
        searchSuggestion = null
        return value
    }
}
