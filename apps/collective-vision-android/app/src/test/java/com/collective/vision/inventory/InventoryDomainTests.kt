package com.collective.vision.inventory

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertTrue

class InventoryDomainTests {
    private val product = InventoryProduct(
        id = "p-1", name = "Paper towels", sku = "PT-001",
        barcode = "012345678905", location = "Warehouse A",
        description = "Six-roll pack", onHand = 20,
    )
    private val state = InventoryState(products = listOf(product))

    @Test
    fun setReceiveAndDeductHaveDifferentMeaning() {
        val set = previewInventoryChange(state, InventoryChangeRequest(
            "p-1", InventoryOperation.SET_ON_HAND, 15, 20, "Warehouse A", "Physical count",
        )).getOrThrow()
        val receive = previewInventoryChange(state, InventoryChangeRequest(
            "p-1", InventoryOperation.RECEIVE, 15, 20, "Warehouse A", "Delivery",
        )).getOrThrow()
        val deduct = previewInventoryChange(state, InventoryChangeRequest(
            "p-1", InventoryOperation.DEDUCT, 15, 20, "Warehouse A", "Damaged",
        )).getOrThrow()
        assertEquals(15, set.newQuantity)
        assertEquals(35, receive.newQuantity)
        assertEquals(5, deduct.newQuantity)
    }

    @Test
    fun confirmationIsRequiredAndMovementIsAudited() {
        val request = InventoryChangeRequest(
            "p-1", InventoryOperation.RECEIVE, 4, 20, "Warehouse A", "Supplier delivery",
        )
        assertIs<InventoryResult.Rejected>(confirmInventoryChange(
            state, request, false, "move-1", "worker-1", InventorySource.MANUAL, 100L,
        ))
        val success = assertIs<InventoryResult.Success>(confirmInventoryChange(
            state, request, true, "move-1", "worker-1", InventorySource.MANUAL, 100L,
        ))
        assertEquals(24, success.state.products.single().onHand)
        assertEquals(1, success.state.movements.size)
        assertEquals(20, success.movement.previousQuantity)
        assertEquals(24, success.movement.newQuantity)
        assertEquals(4, success.movement.delta)
        assertEquals("worker-1", success.movement.actorId)
    }

    @Test
    fun duplicateMovementIdCannotApplyTwice() {
        val request = InventoryChangeRequest(
            "p-1", InventoryOperation.RECEIVE, 2, 20, "Warehouse A", "Delivery",
        )
        val first = assertIs<InventoryResult.Success>(confirmInventoryChange(
            state, request, true, "same-id", "worker", InventorySource.MANUAL, 1L,
        ))
        val second = confirmInventoryChange(
            first.state, request.copy(expectedCurrentQuantity = 22), true,
            "same-id", "worker", InventorySource.MANUAL, 2L,
        )
        assertIs<InventoryResult.Rejected>(second)
        assertEquals(22, first.state.products.single().onHand)
    }

    @Test
    fun staleCountsOverDeductionAndOverflowAreRejected() {
        val stale = previewInventoryChange(state, InventoryChangeRequest(
            "p-1", InventoryOperation.RECEIVE, 1, 19, "Warehouse A", "Delivery",
        ))
        val tooMuch = previewInventoryChange(state, InventoryChangeRequest(
            "p-1", InventoryOperation.DEDUCT, 21, 20, "Warehouse A", "Count",
        ))
        val overflowState = InventoryState(products = listOf(product.copy(onHand = Int.MAX_VALUE)))
        val overflow = previewInventoryChange(overflowState, InventoryChangeRequest(
            "p-1", InventoryOperation.RECEIVE, 1, Int.MAX_VALUE, "Warehouse A", "Delivery",
        ))
        assertTrue(stale.isFailure)
        assertTrue(tooMuch.isFailure)
        assertTrue(overflow.isFailure)
    }

    @Test
    fun archiveAndRestorePreserveProductQuantityAndMovementHistory() {
        val recorded = assertIs<InventoryResult.Success>(confirmInventoryChange(
            state,
            InventoryChangeRequest("p-1", InventoryOperation.RECEIVE, 3, 20, "Warehouse A", "Delivery"),
            true, "move-archive", "worker", InventorySource.MANUAL, 10L,
        )).state
        val archived = setProductArchived(recorded, "p-1", true).getOrThrow()
        assertTrue(archived.products.single().isArchived)
        assertEquals(23, archived.products.single().onHand)
        assertEquals(recorded.movements, archived.movements)

        val restored = setProductArchived(archived, "p-1", false).getOrThrow()
        assertTrue(!restored.products.single().isArchived)
        assertEquals(23, restored.products.single().onHand)
        assertEquals(recorded.movements, restored.movements)
    }

    @Test
    fun archiveRejectsUnknownProduct() {
        assertTrue(setProductArchived(state, "missing", true).isFailure)
    }

    @Test
    fun duplicateSkuAndBarcodeAreRejectedCaseInsensitively() {
        assertTrue(validateProductUniqueness(listOf(product), product.copy(id = "p-2", sku = "pt-001")) != null)
        assertTrue(validateProductUniqueness(
            listOf(product), product.copy(id = "p-3", sku = "PT-003", barcode = "012345678905"),
        ) != null)
        assertEquals(null, validateProductUniqueness(listOf(product), product.copy(name = "Updated name")))
    }
    
    @Test
    fun reversalAppendsCompensatingMovementAndKeepsOriginal() {
        val received = assertIs<InventoryResult.Success>(confirmInventoryChange(
            state,
            InventoryChangeRequest("p-1", InventoryOperation.RECEIVE, 5, 20, "Warehouse A", "Wrong delivery entry"),
            true, "movement-original", "worker", InventorySource.MANUAL, 100L,
        ))
        val reversed = assertIs<InventoryResult.Success>(reverseInventoryMovement(
            received.state, "movement-original", true, "movement-reversal",
            "worker", "Entered the wrong quantity", 200L,
        ))
        assertEquals(20, reversed.state.products.single().onHand)
        assertEquals(2, reversed.state.movements.size)
        assertEquals("movement-original", reversed.state.movements.first().id)
        assertEquals("movement-original", reversed.movement.reversalOfMovementId)
        assertEquals(-5, reversed.movement.delta)
    }

    @Test
    fun reversalRejectsMalformedMovementAuditValues() {
        val malformed = InventoryMovement(
            id = "bad-movement", productId = "p-1", operation = InventoryOperation.RECEIVE,
            quantity = 5, previousQuantity = 20, newQuantity = 25, delta = Int.MIN_VALUE,
            location = "Warehouse A", reason = "Imported record", actorId = "worker",
            source = InventorySource.MANUAL, occurredAtEpochMillis = 100L,
        )
        val result = reverseInventoryMovement(
            state.copy(products = listOf(product.copy(onHand = 25)), movements = listOf(malformed)),
            "bad-movement", true, "bad-reversal", "manager", "Audit correction", 200L,
        )
        assertIs<InventoryResult.Rejected>(result)
    }

    @Test
    fun reversalRequiresConfirmationAndRejectsDuplicatesOrStaleMovement() {
        val first = assertIs<InventoryResult.Success>(confirmInventoryChange(
            state,
            InventoryChangeRequest("p-1", InventoryOperation.RECEIVE, 2, 20, "Warehouse A", "Delivery"),
            true, "movement-one", "worker", InventorySource.MANUAL, 100L,
        ))
        assertIs<InventoryResult.Rejected>(reverseInventoryMovement(
            first.state, "movement-one", false, "rev-no", "worker", "Correction", 200L,
        ))
        val later = assertIs<InventoryResult.Success>(confirmInventoryChange(
            first.state,
            InventoryChangeRequest("p-1", InventoryOperation.RECEIVE, 1, 22, "Warehouse A", "Later delivery"),
            true, "movement-two", "worker", InventorySource.MANUAL, 300L,
        ))
        assertIs<InventoryResult.Rejected>(reverseInventoryMovement(
            later.state, "movement-one", true, "rev-stale", "worker", "Correction", 400L,
        ))
        val reversed = assertIs<InventoryResult.Success>(reverseInventoryMovement(
            first.state, "movement-one", true, "rev-one", "worker", "Correction", 500L,
        ))
        assertIs<InventoryResult.Rejected>(reverseInventoryMovement(
            reversed.state, "movement-one", true, "rev-two", "worker", "Duplicate", 600L,
        ))
    }


    @Test
    fun significantCountWaitsForManagementApprovalAndManagerIsRecorded() {
        val request = InventoryChangeRequest("p-1", InventoryOperation.SET_ON_HAND, 5, 20, "Warehouse A", "Official physical count")
        val submitted = assertIs<InventorySubmissionResult.Pending>(submitInventoryChange(state, request, true, "approval-1", "movement-1", "staff-1", InventorySource.MANUAL, 100L))
        assertEquals(20, submitted.state.products.single().onHand)
        assertEquals(1, submitted.state.pendingApprovals.size)
        val approved = assertIs<InventorySubmissionResult.Applied>(decideInventoryApproval(submitted.state, "approval-1", "manager-7", ManagerApprovalMethod.OFFLINE_PIN, true, "Verified count", "movement-approved", 200L))
        assertEquals(5, approved.state.products.single().onHand)
        assertEquals("manager-7", approved.movement.actorId)
        assertEquals("manager-7", approved.state.approvalHistory.single().decidedBy)
        assertEquals(ManagerApprovalMethod.OFFLINE_PIN, approved.state.approvalHistory.single().method)
        assertTrue(approved.state.pendingApprovals.isEmpty())
    }

    @Test
    fun smallCountAppliesWithoutApproval() {
        val request = InventoryChangeRequest("p-1", InventoryOperation.SET_ON_HAND, 19, 20, "Warehouse A", "Routine count")
        val result = assertIs<InventorySubmissionResult.Applied>(submitInventoryChange(state, request, true, "unused-approval", "small-move", "staff-1", InventorySource.MANUAL, 100L))
        assertEquals(19, result.state.products.single().onHand)
        assertTrue(result.state.pendingApprovals.isEmpty())
    }

    @Test
    fun rejectedAndStaleApprovalsNeverChangeOfficialStock() {
        val request = InventoryChangeRequest("p-1", InventoryOperation.SET_ON_HAND, 5, 20, "Warehouse A", "Official count")
        val pending = assertIs<InventorySubmissionResult.Pending>(submitInventoryChange(state, request, true, "approval-reject", "unused", "staff", InventorySource.MANUAL, 100L))
        val rejected = assertIs<InventorySubmissionResult.Applied>(decideInventoryApproval(pending.state, "approval-reject", "manager-2", ManagerApprovalMethod.ACCOUNT, false, "Please recount", "unused-reject-movement", 200L))
        assertEquals(20, rejected.state.products.single().onHand)
        assertEquals(false, rejected.state.approvalHistory.single().approved)

        val stalePending = assertIs<InventorySubmissionResult.Pending>(submitInventoryChange(state, request.copy(reason = "Second count"), true, "approval-stale", "unused", "staff", InventorySource.MANUAL, 300L))
        val changed = assertIs<InventoryResult.Success>(confirmInventoryChange(stalePending.state, InventoryChangeRequest("p-1", InventoryOperation.RECEIVE, 1, 20, "Warehouse A", "Intervening delivery"), true, "intervening", "worker", InventorySource.MANUAL, 350L)).state
        val decision = assertIs<InventorySubmissionResult.Rejected>(decideInventoryApproval(changed, "approval-stale", "manager-2", ManagerApprovalMethod.ACCOUNT, true, "Approve", "stale-approval-movement", 400L))
        assertTrue(decision.reason.contains("changed"))
        assertEquals(21, changed.products.single().onHand)
    }


    @Test
    fun approvalThresholdsUseAbsoluteOrPercentageAndAreConfigurable() {
        val policy = InventoryApprovalPolicy(absoluteThreshold = 8, percentThreshold = 25)
        assertTrue(policy.requiresApproval(20, 25))
        assertTrue(policy.requiresApproval(100, 108))
        assertTrue(!policy.requiresApproval(100, 107))
        val configuredState = state.copy(approvalPolicy = policy)
        val request = InventoryChangeRequest(
            "p-1", InventoryOperation.SET_ON_HAND, 12, 20, "Warehouse A", "Count",
        )
        assertIs<InventorySubmissionResult.Pending>(submitInventoryChange(
            configuredState, request, true, "custom-policy-approval", "movement", "staff",
            InventorySource.MANUAL, 100L,
        ))
    }

}
