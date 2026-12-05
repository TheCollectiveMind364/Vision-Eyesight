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

struct InventoryMovement: Identifiable, Equatable, Codable {
    let id: UUID
    let productID: UUID
    let operation: InventoryOperation
    let quantity: Int
    let previousQuantity: Int
    let newQuantity: Int
    let delta: Int
    let location: String
    let reason: String
    let actorID: String
    let occurredAt: Date
    let reversalOfMovementID: UUID?

    init(id: UUID = UUID(), productID: UUID, operation: InventoryOperation,
         quantity: Int, previousQuantity: Int, newQuantity: Int, delta: Int,
         location: String, reason: String, actorID: String,
         occurredAt: Date = .now, reversalOfMovementID: UUID? = nil) {
        self.id = id
        self.productID = productID
        self.operation = operation
        self.quantity = quantity
        self.previousQuantity = previousQuantity
        self.newQuantity = newQuantity
        self.delta = delta
        self.location = location
        self.reason = reason
        self.actorID = actorID
        self.occurredAt = occurredAt
        self.reversalOfMovementID = reversalOfMovementID
    }
}
