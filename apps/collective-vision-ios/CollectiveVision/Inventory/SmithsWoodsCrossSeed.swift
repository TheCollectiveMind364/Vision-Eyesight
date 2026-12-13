// Temporary pilot seed — Smith’s Woods Cross public weekly ad items
// Remove after official Square/POS connection is live.
// Expanded for the recognition test so Robbie can see how many catalog items the camera finds.
import Foundation

enum SmithsWoodsCrossSeed {
    /// The test catalog, built once so product IDs stay stable for the whole app run.
    static let recognitionCatalog: [InventoryProduct] = sampleProducts()

    /// Products the live count matches against: the saved inventory plus test-catalog
    /// items it doesn't already have (by SKU). Matches Android, which loads the same
    /// catalog. Nothing here is written to the saved inventory.
    static func recognitionProducts(saved: [InventoryProduct]) -> [InventoryProduct] {
        let savedSKUs = Set(saved.map { $0.sku.lowercased() })
        return saved + recognitionCatalog.filter { !savedSKUs.contains($0.sku.lowercased()) }
    }

    static func sampleProducts() -> [InventoryProduct] {
        [
            // Sodas & Beverages
            InventoryProduct(name: "Coca-Cola 12-pack 12 fl oz cans", sku: "SMITHS-COKE-12PK", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Pepsi 12-pack 12 fl oz cans", sku: "SMITHS-PEPSI-12PK", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "7UP 12-pack 12 fl oz cans", sku: "SMITHS-7UP-12PK", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Coca-Cola / Pepsi / 7UP 6-pack 16.9 fl oz bottles", sku: "SMITHS-SODA-6PK-BTL", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Sprite 12-pack 12 fl oz cans", sku: "SMITHS-SPRITE-12PK", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Dr Pepper 12-pack 12 fl oz cans", sku: "SMITHS-DRPEPPER-12PK", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Kroger Soda 12-pack", sku: "SMITHS-KROGER-SODA-12", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),

            // Chips & Snacks
            InventoryProduct(name: "Lay's Potato Chips 5–8 oz", sku: "SMITHS-LAYS-5-8OZ", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Doritos Tortilla Chips 9–11 oz", sku: "SMITHS-DORITOS", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Cheetos 7–9 oz", sku: "SMITHS-CHEETOS", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Frito-Lay Multipack 18 ct", sku: "SMITHS-FRITO-18CT", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Tostitos Tortilla Chips", sku: "SMITHS-TOSTITOS", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Ruffles Potato Chips", sku: "SMITHS-RUFFLES", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Smartfood Popcorn", sku: "SMITHS-SMARTFOOD", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),

            // Cereals
            InventoryProduct(name: "Kellogg's Frosted Flakes 13–16 oz", sku: "SMITHS-FROSTED-FLAKES", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Kellogg's Frosted Mini-Wheats", sku: "SMITHS-MINI-WHEATS", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "General Mills Cheerios", sku: "SMITHS-CHEERIOS", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Kroger Cereal Select Varieties", sku: "SMITHS-KROGER-CEREAL", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),

            // Dairy
            InventoryProduct(name: "Kroger Milk Half Gallon", sku: "SMITHS-KROGER-MILK-HG", location: "Woods Cross – Dairy", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Kroger Cheese 32 oz", sku: "SMITHS-KROGER-CHEESE-32", location: "Woods Cross – Dairy", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Tillamook Cheese", sku: "SMITHS-TILLAMOOK", location: "Woods Cross – Dairy", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Kroger Large Eggs 18 ct", sku: "SMITHS-KROGER-EGGS-18", location: "Woods Cross – Dairy", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Challenge Butter", sku: "SMITHS-CHALLENGE-BUTTER", location: "Woods Cross – Dairy", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),

            // Frozen
            InventoryProduct(name: "Häagen-Dazs Ice Cream 12.62–14 fl oz", sku: "SMITHS-HAAGEN-DAZS", location: "Woods Cross – Freezer", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Kroger Ice Cream 48 fl oz", sku: "SMITHS-KROGER-IC-48", location: "Woods Cross – Freezer", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Private Selection Ice Cream 48 fl oz", sku: "SMITHS-PS-IC-48", location: "Woods Cross – Freezer", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Ben & Jerry's Ice Cream", sku: "SMITHS-BEN-JERRYS", location: "Woods Cross – Freezer", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Red Baron Pizza", sku: "SMITHS-RED-BARON", location: "Woods Cross – Freezer", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),

            // Produce
            InventoryProduct(name: "Cosmic Crisp Apples", sku: "SMITHS-APPLES-COSMIC", location: "Woods Cross – Produce", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Pink Lady Apples", sku: "SMITHS-APPLES-PINK", location: "Woods Cross – Produce", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Seedless Mandarins 5 lb", sku: "SMITHS-MANDARINS", location: "Woods Cross – Produce", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Raspberries or Blackberries 12 oz", sku: "SMITHS-BERRIES", location: "Woods Cross – Produce", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Kroger Beans or Tomatoes", sku: "SMITHS-KROGER-CANNED", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),

            // Other common
            InventoryProduct(name: "Bounty Paper Towels", sku: "SMITHS-BOUNTY", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Quaker Rice Cakes", sku: "SMITHS-QUAKER-RICE", location: "Woods Cross – Aisle", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Kroger 93% Lean Ground Beef", sku: "SMITHS-KROGER-BEEF", location: "Woods Cross – Meat", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),
            InventoryProduct(name: "Simple Truth Chicken", sku: "SMITHS-SIMPLE-TRUTH-CHICKEN", location: "Woods Cross – Meat", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site."),

            // Added for today’s Kroger Meta recognition test (test catalog only)
            InventoryProduct(name: "Pomelo", sku: "META-TEST-POMELO-001", location: "Woods Cross – Produce", quantity: 0, description: "Temporary Meta camera test item. Not production inventory."),
            InventoryProduct(name: "Contact Solution — 1 bottle", sku: "META-TEST-CONTACT-SOLUTION-001", location: "Woods Cross – Personal Care", quantity: 0, description: "Temporary Meta camera test item. One bottle; not production inventory."),
            InventoryProduct(name: "Kroger Spiral Ham", sku: "SMITHS-KROGER-HAM", location: "Woods Cross – Meat", quantity: 0, description: "Temporary public weekly-ad sample. Confirm on-site.")
        ]
    }
}
