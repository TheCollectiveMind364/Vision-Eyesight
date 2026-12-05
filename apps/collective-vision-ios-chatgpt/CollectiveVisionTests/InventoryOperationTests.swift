import Testing
@testable import CollectiveVision

@Suite("Inventory operation safety")
struct InventoryOperationTests {
    @Test func setReceiveAndDeductHaveDifferentMeanings() {
        #expect(InventoryOperation.setOnHand.resultingQuantity(current: 20, entered: 15) == 15)
        #expect(InventoryOperation.receive.resultingQuantity(current: 20, entered: 15) == 35)
        #expect(InventoryOperation.deduct.resultingQuantity(current: 20, entered: 15) == 5)
    }

    @Test func rejectsNegativeAndOverDeduction() {
        #expect(InventoryOperation.setOnHand.resultingQuantity(current: 10, entered: -1) == nil)
        #expect(InventoryOperation.receive.resultingQuantity(current: 10, entered: -1) == nil)
        #expect(InventoryOperation.deduct.resultingQuantity(current: 10, entered: 11) == nil)
    }

    @Test func preventsIntegerOverflowOnReceipt() {
        #expect(InventoryOperation.receive.resultingQuantity(current: Int.max, entered: 1) == nil)
    }
}


@Suite("Inventory movement reversal safety")
struct InventoryReversalTests {
    @Test func appendsCompensatingMovementAndPreservesOriginal() throws {
        let product = InventoryProduct(name: "Soap", sku: "SOAP-1", location: "A", quantity: 15)
        let original = InventoryMovement(
            productID: product.id, operation: .receive, quantity: 5,
            previousQuantity: 10, newQuantity: 15, delta: 5,
            location: "A", reason: "Delivery", actorID: "tester"
        )
        let result = try applyingInventoryReversal(
            products: [product], movements: [original], movementID: original.id,
            reason: "Wrong delivery count", actorID: "tester"
        )
        #expect(result.products[0].quantity == 10)
        #expect(result.movements.count == 2)
        #expect(result.movements[0] == original)
        #expect(result.movements[1].reversalOfMovementID == original.id)
        #expect(result.movements[1].delta == -5)
    }

    @Test func rejectsStaleAndDuplicateReversals() throws {
        let product = InventoryProduct(name: "Soap", sku: "SOAP-1", location: "A", quantity: 18)
        let original = InventoryMovement(
            productID: product.id, operation: .receive, quantity: 5,
            previousQuantity: 10, newQuantity: 15, delta: 5,
            location: "A", reason: "Delivery", actorID: "tester"
        )
        do {
            _ = try applyingInventoryReversal(products: [product], movements: [original],
                movementID: original.id, reason: "Correction", actorID: "tester")
            Issue.record("Expected stale movement reversal to fail.")
        } catch let error as InventoryReversalError {
            #expect(error == .staleMovement)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
        let currentProduct = InventoryProduct(id: product.id, name: "Soap", sku: "SOAP-1", location: "A", quantity: 15)
        let reversed = InventoryMovement(
            productID: product.id, operation: .receive, quantity: 5,
            previousQuantity: 15, newQuantity: 10, delta: -5,
            location: "A", reason: "Reversal", actorID: "tester",
            reversalOfMovementID: original.id
        )
        do {
            _ = try applyingInventoryReversal(products: [currentProduct], movements: [original, reversed],
                movementID: original.id, reason: "Again", actorID: "tester")
            Issue.record("Expected duplicate reversal to fail.")
        } catch let error as InventoryReversalError {
            #expect(error == .alreadyReversed)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
