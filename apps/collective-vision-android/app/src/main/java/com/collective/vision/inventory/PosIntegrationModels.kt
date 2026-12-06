package com.collective.vision.inventory

import java.net.URI

/** POS connection metadata only. OAuth secrets must never be stored in the mobile app. */
enum class PosProvider { SQUARE }
enum class PosConnectionStatus { NOT_CONNECTED, CONNECTING, CONNECTED, REAUTH_REQUIRED, ERROR }

data class PosConnection(
    val provider: PosProvider = PosProvider.SQUARE,
    val merchantId: String? = null,
    val locationId: String? = null,
    val status: PosConnectionStatus = PosConnectionStatus.NOT_CONNECTED,
    val lastCatalogSyncEpochMillis: Long? = null,
    val lastError: String? = null,
)

data class PosCatalogItem(
    val externalId: String,
    val name: String,
    val sku: String? = null,
    val barcode: String? = null,
    val description: String? = null,
    val quantity: Int? = null,
)

data class PosImportPreview(
    val items: List<PosCatalogItem>,
    val newCount: Int,
    val updateCount: Int,
    val unchangedCount: Int,
    val conflictCount: Int,
)

/** Vendor schedule is a planning record; it does not claim a live carrier/vendor feed. */
data class VendorDeliverySchedule(
    val id: String,
    val vendorName: String,
    val deliveryDateEpochMillis: Long,
    val deliveryWindow: String? = null,
    val referenceNumber: String? = null,
    val notes: String? = null,
    val trackingUrl: String? = null,
    val vendorUrl: String? = null,
) {
    init {
        require(id.isNotBlank()) { "Schedule ID is required." }
        require(vendorName.isNotBlank()) { "Vendor name is required." }
        require(deliveryDateEpochMillis >= 0) { "Delivery date is invalid." }
        require(isSafeWebLink(trackingUrl)) { "Tracking link must use HTTPS." }
        require(isSafeWebLink(vendorUrl)) { "Vendor link must use HTTPS." }
    }
}

private fun isSafeWebLink(value: String?): Boolean {
    if (value.isNullOrBlank()) return true
    return try {
        val uri = URI(value)
        uri.scheme.equals("https", ignoreCase = true) && !uri.host.isNullOrBlank()
    } catch (_: Exception) { false }
}
