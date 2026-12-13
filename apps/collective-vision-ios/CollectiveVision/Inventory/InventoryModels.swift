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

struct InventoryChange: Equatable, Codable {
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

enum InventoryReversalError: Error, Equatable {
    case missingReason
    case missingMovement
    case alreadyReversed
    case missingProduct
    case staleMovement
    case invalidQuantity
}

func applyingInventoryReversal(
    products: [InventoryProduct],
    movements: [InventoryMovement],
    movementID: UUID,
    reason: String,
    actorID: String,
    occurredAt: Date = .now
) throws -> (products: [InventoryProduct], movements: [InventoryMovement]) {
    let explanation = reason.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !explanation.isEmpty else { throw InventoryReversalError.missingReason }
    guard let original = movements.first(where: { $0.id == movementID }) else {
        throw InventoryReversalError.missingMovement
    }
    guard original.reversalOfMovementID == nil,
          !movements.contains(where: { $0.reversalOfMovementID == original.id }) else {
        throw InventoryReversalError.alreadyReversed
    }
    guard original.quantity >= 0, original.previousQuantity >= 0, original.newQuantity >= 0,
          original.delta == original.newQuantity - original.previousQuantity,
          original.occurredAt.timeIntervalSince1970 >= 0 else {
        throw InventoryReversalError.invalidQuantity
    }
    guard let index = products.firstIndex(where: { $0.id == original.productID }) else {
        throw InventoryReversalError.missingProduct
    }
    guard products[index].quantity == original.newQuantity else {
        throw InventoryReversalError.staleMovement
    }
    let (newQuantity, overflow) = products[index].quantity.subtractingReportingOverflow(original.delta)
    guard !overflow, newQuantity >= 0 else { throw InventoryReversalError.invalidQuantity }
    let reversal = InventoryMovement(
        productID: original.productID,
        operation: original.operation,
        quantity: original.delta == Int.min ? Int.max : abs(original.delta),
        previousQuantity: products[index].quantity,
        newQuantity: newQuantity,
        delta: -original.delta,
        location: original.location,
        reason: "REVERSAL of \(original.id.uuidString): \(explanation)",
        actorID: actorID,
        occurredAt: occurredAt,
        reversalOfMovementID: original.id
    )
    var updatedProducts = products
    updatedProducts[index].quantity = newQuantity
    return (updatedProducts, movements + [reversal])
}


enum ManagerApprovalMethod: String, Codable {
    case account
    case offlinePIN
}

struct PendingInventoryApproval: Identifiable, Equatable, Codable {
    let id: UUID
    let change: InventoryChange
    let reason: String
    let submittedBy: String
    let submittedAt: Date
}

struct InventoryApprovalRecord: Identifiable, Equatable, Codable {
    let id: UUID
    let requestID: UUID
    let productID: UUID
    let submittedBy: String
    let decidedBy: String
    let method: ManagerApprovalMethod
    let approved: Bool
    let decisionReason: String
    let previousQuantity: Int
    let requestedQuantity: Int
    let decidedAt: Date
}

enum InventoryApprovalError: Error, Equatable {
    case missingReason
    case missingRequest
    case staleCount
    case invalidManager
}

/// > Note (2026-12-07, Ember/Grok): Under docs/research/inventory/INVENTORY_BUILD_PLAN.md, any AI-suggested count always needs a signed-in human to confirm, whatever its size. The manager threshold (over 10 units or 20%) is an extra layer on top of that.
struct InventoryApprovalPolicy: Equatable, Codable {
    var absoluteThreshold = 10
    var percentThreshold = 20

    func requiresApproval(before: Int, after: Int) -> Bool {
        let delta = abs(after - before)
        guard delta > 0 else { return false }
        return delta >= absoluteThreshold || Double(delta) * 100.0 / Double(max(before, 1)) >= Double(percentThreshold)
    }
}
