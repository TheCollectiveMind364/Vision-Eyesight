// Temporary pilot seed — Smith’s Woods Cross public weekly ad items
// Remove after official Square/POS connection is live.
// Expanded for the recognition test so both platforms can see how many catalog items the camera finds.
package com.collective.vision.inventory

object SmithsWoodsCrossSeed {
    fun sampleProducts(): List<InventoryProduct> = listOf(
        // Sodas & Beverages
        InventoryProduct(id = "smiths-coke-12pk", name = "Coca-Cola 12-pack 12 fl oz cans", sku = "SMITHS-COKE-12PK", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 6),
        InventoryProduct(id = "smiths-pepsi-12pk", name = "Pepsi 12-pack 12 fl oz cans", sku = "SMITHS-PEPSI-12PK", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 6),
        InventoryProduct(id = "smiths-7up-12pk", name = "7UP 12-pack 12 fl oz cans", sku = "SMITHS-7UP-12PK", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 6),
        InventoryProduct(id = "smiths-soda-6pk-bottle", name = "Coca-Cola / Pepsi / 7UP 6-pack 16.9 fl oz bottles", sku = "SMITHS-SODA-6PK-BTL", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-sprite-12pk", name = "Sprite 12-pack 12 fl oz cans", sku = "SMITHS-SPRITE-12PK", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 6),
        InventoryProduct(id = "smiths-drpepper-12pk", name = "Dr Pepper 12-pack 12 fl oz cans", sku = "SMITHS-DRPEPPER-12PK", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 6),

        // Chips & Snacks
        InventoryProduct(id = "smiths-lays-chips", name = "Lay's Potato Chips 5–8 oz", sku = "SMITHS-LAYS-5-8OZ", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 8),
        InventoryProduct(id = "smiths-doritos", name = "Doritos Tortilla Chips 9–11 oz", sku = "SMITHS-DORITOS", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 8),
        InventoryProduct(id = "smiths-cheetos", name = "Cheetos 7–9 oz", sku = "SMITHS-CHEETOS", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 8),
        InventoryProduct(id = "smiths-frito-multipack", name = "Frito-Lay Multipack 18 ct", sku = "SMITHS-FRITO-18CT", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-tostitos", name = "Tostitos Tortilla Chips", sku = "SMITHS-TOSTITOS", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 8),
        InventoryProduct(id = "smiths-ruffles", name = "Ruffles Potato Chips", sku = "SMITHS-RUFFLES", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 8),

        // Cereals
        InventoryProduct(id = "smiths-frosted-flakes", name = "Kellogg's Frosted Flakes 13–16 oz", sku = "SMITHS-FROSTED-FLAKES", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-mini-wheats", name = "Kellogg's Frosted Mini-Wheats", sku = "SMITHS-MINI-WHEATS", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-cheerios", name = "General Mills Cheerios", sku = "SMITHS-CHEERIOS", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),

        // Dairy
        InventoryProduct(id = "smiths-kroger-milk", name = "Kroger Milk Half Gallon", sku = "SMITHS-KROGER-MILK-HG", location = "Woods Cross – Dairy", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 6),
        InventoryProduct(id = "smiths-kroger-cheese", name = "Kroger Cheese 32 oz", sku = "SMITHS-KROGER-CHEESE-32", location = "Woods Cross – Dairy", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-eggs", name = "Kroger Large Eggs 18 ct", sku = "SMITHS-KROGER-EGGS-18", location = "Woods Cross – Dairy", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 6),

        // Frozen
        InventoryProduct(id = "smiths-haagen-dazs", name = "Häagen-Dazs Ice Cream 12.62–14 fl oz", sku = "SMITHS-HAAGEN-DAZS", location = "Woods Cross – Freezer", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-kroger-icecream", name = "Kroger Ice Cream 48 fl oz", sku = "SMITHS-KROGER-IC-48", location = "Woods Cross – Freezer", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-ps-icecream", name = "Private Selection Ice Cream 48 fl oz", sku = "SMITHS-PS-IC-48", location = "Woods Cross – Freezer", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-ben-jerrys", name = "Ben & Jerry's Ice Cream", sku = "SMITHS-BEN-JERRYS", location = "Woods Cross – Freezer", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),

        // Produce & other
        InventoryProduct(id = "smiths-apples", name = "Cosmic Crisp Apples", sku = "SMITHS-APPLES-COSMIC", location = "Woods Cross – Produce", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 10),
        InventoryProduct(id = "smiths-mandarins", name = "Seedless Mandarins 5 lb", sku = "SMITHS-MANDARINS", location = "Woods Cross – Produce", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 6),
        InventoryProduct(id = "smiths-bounty", name = "Bounty Paper Towels", sku = "SMITHS-BOUNTY", location = "Woods Cross – Aisle", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4),
        InventoryProduct(id = "smiths-kroger-beef", name = "Kroger 93% Lean Ground Beef", sku = "SMITHS-KROGER-BEEF", location = "Woods Cross – Meat", description = "Temporary public weekly-ad sample. Confirm on-site.", onHand = 0, lowStockThreshold = 4)
    )
}
