import Foundation

// ... existing enums and structs ...

struct InventoryProduct: Identifiable, Equatable, Codable {
    let id: UUID
    var name: String
    var sku: String
    var location: String
    var quantity: Int
    var barcode: String?
    var description: String?
    /// Optional package dimensions in millimeters. Dimensions, not box/bag decisions.
    var lengthMm: Int?
    var widthMm: Int?
    var heightMm: Int?

    init(id: UUID = UUID(), name: String, sku: String, location: String, quantity: Int, barcode: String? = nil, description: String? = nil, lengthMm: Int? = nil, widthMm: Int? = nil, heightMm: Int? = nil) {
        self.id = id
        self.name = name
        self.sku = sku
        self.location = location
        self.quantity = quantity
        self.barcode = barcode
        self.description = description
        self.lengthMm = lengthMm
        self.widthMm = widthMm
        self.heightMm = heightMm
    }
}

// ... rest of file unchanged ...
