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

    @Test fun posConnectionDefaultsToDisconnected() {
        assertEquals(PosConnectionStatus.NOT_CONNECTED, PosConnection().status)
        assertEquals(PosProvider.SQUARE, PosConnection().provider)
    }
}
