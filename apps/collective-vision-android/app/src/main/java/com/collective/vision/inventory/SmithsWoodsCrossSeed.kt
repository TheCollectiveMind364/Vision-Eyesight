// Temporary pilot seed — Smith’s Woods Cross public weekly ad items
// Remove after official Square/POS connection is live.
//
// Callers write this list into saved inventory only through decideTestCatalogSeed,
// and only when test mode is explicitly on and the saved product list is empty.
// Test mode defaults to off. Existing saved products are left in place.
// Every product returned here is marked isSampleCatalog so official counts,
// export, and Square catalog matching can tell sample rows from shop stock.
package com.collective.vision.inventory

object SmithsWoodsCrossSeed {
    fun sampleProducts(): List<InventoryProduct> = listOf(
        // Sodas
        InventoryProduct(
            id = "smiths-coke-12pk",
            name = "Coca-Cola 12-pack 12 fl oz cans",
            sku = "SMITHS-COKE-12PK",
            location = "Woods Cross – Aisle",
            description = "Temporary public weekly-ad sample. Confirm on-site. Mix & match.",
            onHand = 0,
            lowStockThreshold = 6
        ),
        InventoryProduct(
            id = "smiths-pepsi-12pk",
            name = "Pepsi 12-pack 12 fl oz cans",
            sku = "SMITHS-PEPSI-12PK",
            location = "Woods Cross – Aisle",
            description = "Temporary public weekly-ad sample. Confirm on-site. Mix & match.",
            onHand = 0,
            lowStockThreshold = 6
        ),
        InventoryProduct(
            id = "smiths-7up-12pk",
            name = "7UP 12-pack 12 fl oz cans",
            sku = "SMITHS-7UP-12PK",
            location = "Woods Cross – Aisle",
            description = "Temporary public weekly-ad sample. Confirm on-site. Mix & match.",
            onHand = 0,
            lowStockThreshold = 6
        ),
        InventoryProduct(
            id = "smiths-soda-6pk-bottle",
            name = "Coca-Cola / Pepsi / 7UP 6-pack 16.9 fl oz bottles",
            sku = "SMITHS-SODA-6PK-BTL",
            location = "Woods Cross – Aisle",
            description = "Temporary public weekly-ad sample. $3.99 ea with digital coupon. Confirm on-site.",
            onHand = 0,
            lowStockThreshold = 4
        ),
        // Chips
        InventoryProduct(
            id = "smiths-lays-chips",
            name = "Lay's Potato Chips 5–8 oz",
            sku = "SMITHS-LAYS-5-8OZ",
            location = "Woods Cross – Aisle",
            description = "Temporary public weekly-ad sample. Mix & match with Cheetos/SunChips. Confirm on-site.",
            onHand = 0,
            lowStockThreshold = 8
        ),
        InventoryProduct(
            id = "smiths-frito-multipack",
            name = "Frito-Lay Multipack 18 ct",
            sku = "SMITHS-FRITO-18CT",
            location = "Woods Cross – Aisle",
            description = "Temporary public weekly-ad sample. $8.99 ea with digital coupon. Confirm on-site.",
            onHand = 0,
            lowStockThreshold = 4
        ),
        // Ice Cream
        InventoryProduct(
            id = "smiths-haagen-dazs",
            name = "Häagen-Dazs Ice Cream 12.62–14 fl oz or bars 3 ct",
            sku = "SMITHS-HAAGEN-DAZS",
            location = "Woods Cross – Freezer",
            description = "Temporary public weekly-ad sample. $2.99 ea with digital coupon. Confirm on-site.",
            onHand = 0,
            lowStockThreshold = 4
        ),
        // Added for today’s Kroger Meta recognition test (test catalog only)
        InventoryProduct(
            id = "meta-test-pomelo-001",
            name = "Pomelo",
            sku = "META-TEST-POMELO-001",
            location = "Woods Cross – Produce",
            description = "Temporary Meta camera test item. Not production inventory.",
            onHand = 0,
            lowStockThreshold = 1
        ),
        InventoryProduct(
            id = "meta-test-contact-solution-001",
            name = "Contact Solution — 1 bottle",
            sku = "META-TEST-CONTACT-SOLUTION-001",
            location = "Woods Cross – Personal Care",
            description = "Temporary Meta camera test item. One bottle; not production inventory.",
            onHand = 0,
            lowStockThreshold = 1
        ),
        InventoryProduct(
            id = "smiths-kroger-icecream",
            name = "Kroger Ice Cream 48 fl oz",
            sku = "SMITHS-KROGER-IC-48",
            location = "Woods Cross – Freezer",
            description = "Temporary public weekly-ad sample. 2/$5.00 with card. Confirm on-site.",
            onHand = 0,
            lowStockThreshold = 4
        ),
    ).map { product -> product.copy(isSampleCatalog = true) }
}
