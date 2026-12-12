// Temporary pilot seed — Smith’s Woods Cross public weekly ad items
// Remove after official Square/POS connection is live.
import Foundation

enum SmithsWoodsCrossSeed {
    static func sampleProducts() -> [InventoryProduct] {
        [
            // Sodas
            InventoryProduct(
                name: "Coca-Cola 12-pack 12 fl oz cans",
                sku: "SMITHS-COKE-12PK",
                location: "Woods Cross – Aisle",
                quantity: 0,
                description: "Temporary public weekly-ad sample. Confirm on-site. Mix & match."
            ),
            InventoryProduct(
                name: "Pepsi 12-pack 12 fl oz cans",
                sku: "SMITHS-PEPSI-12PK",
                location: "Woods Cross – Aisle",
                quantity: 0,
                description: "Temporary public weekly-ad sample. Confirm on-site. Mix & match."
            ),
            InventoryProduct(
                name: "7UP 12-pack 12 fl oz cans",
                sku: "SMITHS-7UP-12PK",
                location: "Woods Cross – Aisle",
                quantity: 0,
                description: "Temporary public weekly-ad sample. Confirm on-site. Mix & match."
            ),
            InventoryProduct(
                name: "Coca-Cola / Pepsi / 7UP 6-pack 16.9 fl oz bottles",
                sku: "SMITHS-SODA-6PK-BTL",
                location: "Woods Cross – Aisle",
                quantity: 0,
                description: "Temporary public weekly-ad sample. $3.99 ea with digital coupon. Confirm on-site."
            ),
            // Chips
            InventoryProduct(
                name: "Lay's Potato Chips 5–8 oz",
                sku: "SMITHS-LAYS-5-8OZ",
                location: "Woods Cross – Aisle",
                quantity: 0,
                description: "Temporary public weekly-ad sample. Mix & match with Cheetos/SunChips. Confirm on-site."
            ),
            InventoryProduct(
                name: "Frito-Lay Multipack 18 ct",
                sku: "SMITHS-FRITO-18CT",
                location: "Woods Cross – Aisle",
                quantity: 0,
                description: "Temporary public weekly-ad sample. $8.99 ea with digital coupon. Confirm on-site."
            ),
            // Ice Cream
            InventoryProduct(
                name: "Häagen-Dazs Ice Cream 12.62–14 fl oz or bars 3 ct",
                sku: "SMITHS-HAAGEN-DAZS",
                location: "Woods Cross – Freezer",
                quantity: 0,
                description: "Temporary public weekly-ad sample. $2.99 ea with digital coupon. Confirm on-site."
            ),
            InventoryProduct(
                name: "Kroger Ice Cream 48 fl oz",
                sku: "SMITHS-KROGER-IC-48",
                location: "Woods Cross – Freezer",
                quantity: 0,
                description: "Temporary public weekly-ad sample. 2/$5.00 with card. Confirm on-site."
            )
        ]
    }
}
