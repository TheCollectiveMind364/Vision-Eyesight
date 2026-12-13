package com.collective.vision.inventory

/**
 * Square data-transfer models. These are deliberately token-free: mobile apps
 * must never contain Square application secrets or seller access/refresh tokens.
 * A trusted backend will own OAuth, token refresh, webhooks, and Square API calls.
 */
data class SquareCatalogVariation(
    val variationId: String,
    val itemId: String,
    val itemName: String,
    val variationName: String?,
    val sku: String?,
    val barcode: String?,
    val locationId: String,
    val locationName: String,
    val description: String?,
    val quantity: Int?,
)

data class SquareCatalogImportCandidate(
    val squareVariationId: String,
    val name: String,
    val sku: String,
    val barcode: String?,
    val location: String,
    val description: String?,
    val quantity: Int?,
)

enum class SquareImportAction { CREATE, UPDATE_MATCHED, UNCHANGED, NEEDS_REVIEW }

data class SquareImportDecision(
    val candidate: SquareCatalogImportCandidate,
    val action: SquareImportAction,
    val matchedLocalProductId: String? = null,
    val reason: String,
)

/**
 * Converts Square item variations into a reviewable import plan.
 * No local data is changed here. SKU/barcode collisions are surfaced for review.
 */
fun previewSquareCatalogImport(
    localProducts: List<InventoryProduct>,
    squareVariations: List<SquareCatalogVariation>,
): List<SquareImportDecision> {
    val officialLocalProducts = productsEligibleForOfficialInventory(localProducts)
    return squareVariations.map { variation ->
    val sku = variation.sku?.trim().orEmpty().ifEmpty { variation.variationId }
    val candidate = SquareCatalogImportCandidate(
        squareVariationId = variation.variationId,
        name = listOfNotNull(variation.itemName, variation.variationName?.takeIf { it.isNotBlank() })
            .joinToString(" — "),
        sku = sku,
        barcode = variation.barcode?.trim()?.takeIf { it.isNotEmpty() },
        location = variation.locationName,
        description = variation.description,
        quantity = variation.quantity,
    )
    val skuMatches = officialLocalProducts.filter { it.sku.trim().equals(sku, ignoreCase = true) }
    val barcodeMatches = candidate.barcode?.let { code ->
        officialLocalProducts.filter { it.barcode?.trim()?.equals(code, ignoreCase = true) == true }
    }.orEmpty()
    val allMatches = (skuMatches + barcodeMatches).distinctBy { it.id }
    when {
        allMatches.size > 1 -> SquareImportDecision(candidate, SquareImportAction.NEEDS_REVIEW, reason = "SKU and barcode point to different local products.")
        allMatches.size == 1 -> {
            val match = allMatches.single()
            val conflictingIdentity = skuMatches.isNotEmpty() && barcodeMatches.isNotEmpty() &&
                skuMatches.singleOrNull()?.id != barcodeMatches.singleOrNull()?.id
            if (conflictingIdentity) SquareImportDecision(candidate, SquareImportAction.NEEDS_REVIEW, reason = "Conflicting product identity.")
            else {
                val unchanged = match.name == candidate.name &&
                    match.sku.equals(candidate.sku, ignoreCase = true) &&
                    match.barcode == candidate.barcode &&
                    match.location == candidate.location &&
                    match.description == candidate.description &&
                    (candidate.quantity == null || match.onHand == candidate.quantity)
                SquareImportDecision(
                    candidate,
                    if (unchanged) SquareImportAction.UNCHANGED else SquareImportAction.UPDATE_MATCHED,
                    match.id,
                    if (unchanged) "Product and quantity already match Square." else "Matched by SKU or barcode. Review fields and stock before applying."
                )
            }
        }
        else -> SquareImportDecision(candidate, SquareImportAction.CREATE, reason = "No local SKU or barcode match. Review before creating.")
    }
    }
}

/** OAuth and sync are backend-mediated; never accept credentials in the mobile app. */
enum class SquareLinkState { NOT_CONNECTED, CONNECTING, CONNECTED, REAUTH_REQUIRED, ERROR }

data class SquareConnectionSummary(
    val state: SquareLinkState = SquareLinkState.NOT_CONNECTED,
    val merchantName: String? = null,
    val locationNames: List<String> = emptyList(),
    val lastCatalogSyncEpochMillis: Long? = null,
    val lastInventorySyncEpochMillis: Long? = null,
)
