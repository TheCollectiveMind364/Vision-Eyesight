import Foundation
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

    @Test func rejectsMalformedMovementAuditValues() throws {
        let product = InventoryProduct(name: "Soap", sku: "SOAP-1", location: "A", quantity: 25)
        let malformed = InventoryMovement(
            productID: product.id, operation: .receive, quantity: 5,
            previousQuantity: 20, newQuantity: 25, delta: Int.min,
            location: "A", reason: "Imported record", actorID: "tester"
        )
        do {
            _ = try applyingInventoryReversal(products: [product], movements: [malformed],
                movementID: malformed.id, reason: "Audit correction", actorID: "tester")
            Issue.record("Expected malformed movement to be rejected.")
        } catch let error as InventoryReversalError {
            #expect(error == .invalidQuantity)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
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


@Suite("Management approval workflow")
struct InventoryApprovalTests {
    @MainActor
    private func makeModel() -> InventoryScreenModel {
        let product = InventoryProduct(name: "Test product", sku: "TEST-1", location: "A", quantity: 20)
        let store = InventoryStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        return InventoryScreenModel(store: store, initialProducts: [product])
    }


    @Test func approvalThresholdsUseAbsoluteOrPercentageAndCanBeCustomized() {
        let policy = InventoryApprovalPolicy(absoluteThreshold: 8, percentThreshold: 25)
        #expect(policy.requiresApproval(before: 20, after: 25))
        #expect(policy.requiresApproval(before: 100, after: 108))
        #expect(!policy.requiresApproval(before: 100, after: 107))
    }

    @Test func significantCountIsHeldUntilManagerApproval() async {
        await MainActor.run {
            let model = makeModel()
            model.selectedProductID = model.products[0].id
            model.operation = .setOnHand
            model.enteredQuantity = "5"
            model.adjustmentReason = "Official physical count"
            model.requestConfirmation()
            model.confirmChange()
            #expect(model.products[0].quantity == 20)
            #expect(model.pendingApprovals.count == 1)

            let request = model.pendingApprovals[0]
            model.decideApproval(request.id, managerID: "manager-1", method: .offlinePIN,
                                 approved: true, reason: "Verified recount")
            #expect(model.products[0].quantity == 5)
            #expect(model.pendingApprovals.isEmpty)
            #expect(model.approvalHistory.last?.decidedBy == "manager-1")
            #expect(model.movements.last?.actorID == "manager-1")
        }
    }

    @Test func routineCountAppliesWithoutManagerApproval() async {
        await MainActor.run {
            let model = makeModel()
            model.selectedProductID = model.products[0].id
            model.operation = .setOnHand
            model.enteredQuantity = "19"
            model.adjustmentReason = "Routine shelf count"
            model.requestConfirmation()
            model.confirmChange()
            #expect(model.products[0].quantity == 19)
            #expect(model.pendingApprovals.isEmpty)
            #expect(model.movements.last?.reason == "Routine shelf count")
        }
    }

    @Test func rejectedAndStaleApprovalsDoNotChangeOfficialCount() async {
        await MainActor.run {
            let rejectedModel = makeModel()
            rejectedModel.selectedProductID = rejectedModel.products[0].id
            rejectedModel.operation = .setOnHand
            rejectedModel.enteredQuantity = "5"
            rejectedModel.adjustmentReason = "Official count"
            rejectedModel.requestConfirmation()
            rejectedModel.confirmChange()
            let rejectedRequest = rejectedModel.pendingApprovals[0]
            rejectedModel.decideApproval(rejectedRequest.id, managerID: "manager-2", method: .account,
                                         approved: false, reason: "Please recount")
            #expect(rejectedModel.products[0].quantity == 20)
            #expect(rejectedModel.approvalHistory.last?.approved == false)

            let staleModel = makeModel()
            staleModel.selectedProductID = staleModel.products[0].id
            staleModel.operation = .setOnHand
            staleModel.enteredQuantity = "5"
            staleModel.adjustmentReason = "Official count"
            staleModel.requestConfirmation()
            staleModel.confirmChange()
            let staleRequest = staleModel.pendingApprovals[0]
            staleModel.products[0].quantity = 21
            staleModel.decideApproval(staleRequest.id, managerID: "manager-2", method: .account,
                                      approved: true, reason: "Approve")
            #expect(staleModel.products[0].quantity == 21)
            #expect(staleModel.pendingApprovals.count == 1)
            #expect(staleModel.errorMessage?.contains("Stock changed") == true)
        }
    }
}


@Suite("Approval persistence safety")
struct ApprovalPersistenceSafetyTests {
    @MainActor
    @Test func failedSaveDoesNotPublishPendingApprovalOrChangeOfficialStock() throws {
        let blocker = FileManager.default.temporaryDirectory
            .appendingPathComponent("inventory-save-blocker-\\(UUID().uuidString)")
        try Data("not a directory".utf8).write(to: blocker)
        defer { try? FileManager.default.removeItem(at: blocker) }

        let store = InventoryStore(fileURL: blocker.appendingPathComponent("inventory.json"))
        let initialProduct = InventoryProduct(name: "Test product", sku: "TEST-1", location: "A", quantity: 20)
        let model = InventoryScreenModel(store: store, initialProducts: [initialProduct])
        let product = try #require(model.products.first)
        let change = InventoryChange(
            productID: product.id,
            operation: .setOnHand,
            enteredQuantity: 1,
            previousQuantity: product.quantity,
            newQuantity: 1
        )

        let saved = model.submitForApproval(
            change: change,
            reason: "Physical count",
            submittedBy: "staff"
        )

        #expect(!saved)
        #expect(model.products.first?.quantity == product.quantity)
        #expect(model.pendingApprovals.isEmpty)
        #expect(model.errorMessage != nil)
    }
}
