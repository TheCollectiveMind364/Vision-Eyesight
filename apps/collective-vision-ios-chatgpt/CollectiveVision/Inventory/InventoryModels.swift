import Foundation

enum InventoryOperation: String, CaseIterable, Identifiable, Codable {
    case setOnHand = "Set on hand"
    case receive = "Receive / add"
    case deduct = "Deduct"

    var id: String { rawValue }

    func resultingQuantity(current: Int, entered: Int) -> Int? {
        guard current >= 0, entered >= 0 else { return nil }
        switch self {
        case .setOnHand:
            return entered
        case .receive:
            return current.addingReportingOverflow(entered).overflow ? nil : current + entered
        case .deduct:
            guard entered <= current else { return nil }
            return current - entered
        }
    }
}

struct InventoryProduct: Identifiable, Equatable, Codable {
    let id: UUID
    var name: String
    var sku: String
    var location: String
    var quantity: Int
    var barcode: String?
    var description: String?

    init(id: UUID = UUID(), name: String, sku: String, location: String, quantity: Int, barcode: String? = nil, description: String? = nil) {
        self.id = id
        self.name = name
        self.sku = sku
        self.location = location
        self.quantity = quantity
        self.barcode = barcode
        self.description = description
    }
}

struct InventoryChange: Equatable {
    let productID: UUID
    let operation: InventoryOperation
    let enteredQuantity: Int
    let previousQuantity: Int
    let newQuantity: Int

    var delta: Int { newQuantity - previousQuantity }
}
