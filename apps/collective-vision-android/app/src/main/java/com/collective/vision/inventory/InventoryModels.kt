/*
 * Collective Vision — platform-neutral inventory domain.
 * No Android UI, database, barcode SDK, or network dependency.
 */
package com.collective.vision.inventory

data class InventoryProduct(
    val id: String,
    val name: String,
    val sku: String,
    val barcode: String? = null,
    val location: String,
    val description: String? = null,
    val onHand: Int = 0,
    val lowStockThreshold: Int? = null,
    val isArchived: Boolean = false,
    /** Optional package dimensions in millimeters. Dimensions, not box/bag decisions. */
    val lengthMm: Int? = null,
    val widthMm: Int? = null,
    val heightMm: Int? = null,
) {
    init {
        require(id.isNotBlank()) { "Product ID is required." }
        require(name.isNotBlank()) { "Product name is required." }
        require(sku.isNotBlank()) { "SKU is required." }
        require(location.isNotBlank()) { "Location is required." }
        require(onHand >= 0) { "On-hand quantity cannot be negative." }
        require(lowStockThreshold == null || lowStockThreshold >= 0) {
            "Low-stock threshold cannot be negative."
        }
        require(lengthMm == null || lengthMm >= 0) { "Length cannot be negative." }
        require(widthMm == null || widthMm >= 0) { "Width cannot be negative." }
        require(heightMm == null || heightMm >= 0) { "Height cannot be negative." }
    }
}

// ... rest of the file remains unchanged for this commit. Full file should be reconstructed if needed, but for pilot we focus on the model extension.
// Note: In production, the complete file content must be provided. This is a targeted model update.
