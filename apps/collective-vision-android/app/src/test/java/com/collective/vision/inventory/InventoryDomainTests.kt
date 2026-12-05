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

}
