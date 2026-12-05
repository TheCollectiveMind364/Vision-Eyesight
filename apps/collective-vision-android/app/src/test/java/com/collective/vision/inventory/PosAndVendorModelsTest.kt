package com.collective.vision.inventory

import org.junit.Assert.*
import org.junit.Test

class PosAndVendorModelsTest {
    @Test fun vendorScheduleAcceptsHttpsLinks() {
        val schedule = VendorDeliverySchedule(
            id = "delivery-1", vendorName = "Acme Supply",
            deliveryDateEpochMillis = 1_800_000_000_000,
            trackingUrl = "https://vendor.example/track/123",
            vendorUrl = "https://vendor.example"
        )
        assertEquals("Acme Supply", schedule.vendorName)
    }

    @Test(expected = IllegalArgumentException::class)
    fun vendorScheduleRejectsInsecureLinks() {
        VendorDeliverySchedule(
            id = "delivery-2", vendorName = "Acme Supply",
            deliveryDateEpochMillis = 1_800_000_000_000,
            trackingUrl = "http://vendor.example/track"
        )
    }

    @Test fun squareImportMatchesBySkuWithoutChangingStock() {
        val local = InventoryProduct(id = "local-1", name = "Coffee", sku = "COF-1", location = "Shelf A", onHand = 12)
        val square = SquareCatalogVariation("sq-var-1", "sq-item-1", "Coffee", "12 oz", "COF-1", null, "sq-loc-1", "Front", null, 9)
        val decision = previewSquareCatalogImport(listOf(local), listOf(square)).single()
        assertEquals(SquareImportAction.UPDATE_MATCHED, decision.action)
        assertEquals("local-1", decision.matchedLocalProductId)
        assertEquals(12, local.onHand)
    }

    @Test fun squareImportCreatesUnmatchedItemAsPreviewOnly() {
        val square = SquareCatalogVariation("sq-new", "sq-item-new", "New item", null, "NEW-1", null, "loc-1", "Front", null, 3)
        val decision = previewSquareCatalogImport(emptyList(), listOf(square)).single()
        assertEquals(SquareImportAction.CREATE, decision.action)
        assertEquals("NEW-1", decision.candidate.sku)
    }

    @Test fun squareImportMarksExactMatchUnchanged() {
        val local = InventoryProduct(id = "same-1", name = "Coffee", sku = "COF-1", location = "Front", onHand = 9)
        val square = SquareCatalogVariation("sq-var-same", "sq-item", "Coffee", null, "COF-1", null, "loc", "Front", null, 9)
        val decision = previewSquareCatalogImport(listOf(local), listOf(square)).single()
        assertEquals(SquareImportAction.UNCHANGED, decision.action)
    }

    @Test fun posConnectionDefaultsToDisconnected() {
        assertEquals(PosConnectionStatus.NOT_CONNECTED, PosConnection().status)
        assertEquals(PosProvider.SQUARE, PosConnection().provider)
    }
}
