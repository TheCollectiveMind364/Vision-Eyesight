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
