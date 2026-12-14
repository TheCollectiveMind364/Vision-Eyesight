package com.collective.vision.inventory

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertSame
import kotlin.test.assertTrue

class TestCatalogSeedingTest {
    @Test
    fun changingTestModeRequiresAnAcceptedManagerPin() {
        assertEquals(TestModeToggleResult.PIN_REQUIRED, decideTestModeToggle(managerPinEnrolled = false, managerPinAccepted = false))
        assertEquals(TestModeToggleResult.PIN_REQUIRED, decideTestModeToggle(managerPinEnrolled = false, managerPinAccepted = true))
        assertEquals(TestModeToggleResult.PIN_REJECTED, decideTestModeToggle(managerPinEnrolled = true, managerPinAccepted = false))
        assertEquals(TestModeToggleResult.ALLOWED, decideTestModeToggle(managerPinEnrolled = true, managerPinAccepted = true))
    }

    @Test
    fun testModeDefaultsOffWhenThePreferenceIsMissing() {
        assertFalse(DEFAULT_TEST_CATALOG_SEEDING_ENABLED)
        assertFalse(readTestCatalogSeedingEnabled(null))
        assertFalse(readTestCatalogSeedingEnabled(false))
        assertTrue(readTestCatalogSeedingEnabled(true))
    }

    @Test
    fun emptyStoreStaysEmptyWhenTestModeIsOff() {
        val loaded = InventoryState()
        val decision = decideTestCatalogSeed(loaded, testCatalogSeedingEnabled = false)

        assertFalse(decision.persist)
        assertSame(loaded, decision.state)
        assertTrue(decision.state.products.isEmpty())
        assertTrue(decision.state.movements.isEmpty())
        assertTrue(decision.state.products.none { it.sku.startsWith("META-TEST-") })
    }

    @Test
    fun emptyStoreIsSeededWhenTestModeIsOn() {
        val loaded = InventoryState(
            movements = listOf(sampleMovement(id = "kept-movement")),
            approvalPolicy = InventoryApprovalPolicy(absoluteThreshold = 12, percentThreshold = 25),
        )
        val decision = decideTestCatalogSeed(loaded, testCatalogSeedingEnabled = true)
        val sample = SmithsWoodsCrossSeed.sampleProducts()

        assertTrue(decision.persist)
        assertEquals(sample, decision.state.products)
        assertEquals(loaded.movements, decision.state.movements.take(loaded.movements.size))
        assertEquals(sample.size, decision.state.movements.size - loaded.movements.size)
        assertTrue(decision.state.movements.drop(loaded.movements.size).all { it.source == InventorySource.TEST_SEED })
        assertEquals(loaded.pendingApprovals, decision.state.pendingApprovals)
        assertEquals(loaded.approvalHistory, decision.state.approvalHistory)
        assertEquals(loaded.approvalPolicy, decision.state.approvalPolicy)
        assertTrue(decision.state.products.any { it.sku == "META-TEST-POMELO-001" })
        assertTrue(decision.state.products.any { it.sku == "META-TEST-CONTACT-SOLUTION-001" })
        assertTrue(decision.state.products.all { it.isSampleCatalog })
        assertTrue(decision.state.products.any { it.sku == "SMITHS-COKE-12PK" && it.isSampleCatalog })
    }

    @Test
    fun seedingRecordsOneTestSeedAuditMovementPerSampleProduct() {
        val occurredAt = 1_735_000_000_000L
        val decision = decideTestCatalogSeed(
            InventoryState(),
            testCatalogSeedingEnabled = true,
            seedOccurredAtEpochMillis = occurredAt,
            seedActorId = "  ",
        )
        val sample = SmithsWoodsCrossSeed.sampleProducts()

        assertTrue(decision.persist)
        assertEquals(sample, decision.state.products)
        assertEquals(sample.map { it.id }, decision.state.movements.map { it.productId })
        assertTrue(decision.state.movements.all { movement ->
            movement.source == InventorySource.TEST_SEED &&
                movement.actorId == TEST_SEED_ACTOR_ID &&
                movement.reason == TEST_SEED_MOVEMENT_REASON &&
                movement.occurredAtEpochMillis == occurredAt &&
                movement.previousQuantity == 0 &&
                movement.newQuantity == movement.quantity &&
                movement.delta == movement.newQuantity
        })
        assertTrue(decision.state.products.all { product -> product.onHand == 0 })
        assertTrue(decision.state.movements.all { it.delta == 0 })
        assertTrue(sample.any { it.sku == "SMITHS-COKE-12PK" })
        assertEquals(sample.size, decision.state.movements.map { it.productId }.distinct().size)
        assertTrue(decision.state.pendingApprovals.isEmpty())
        assertTrue(decision.state.approvalHistory.isEmpty())

        val named = decideTestCatalogSeed(
            InventoryState(),
            testCatalogSeedingEnabled = true,
            seedOccurredAtEpochMillis = occurredAt,
            seedActorId = "manager-local",
        )
        assertTrue(named.state.movements.all { it.actorId == "manager-local" && it.source == InventorySource.TEST_SEED })

        val collision = decideTestCatalogSeed(
            InventoryState(movements = listOf(sampleMovement(id = "test-seed-smiths-coke-12pk", productId = "other"))),
            testCatalogSeedingEnabled = true,
            seedOccurredAtEpochMillis = occurredAt,
        )
        assertEquals(
            "test-seed-smiths-coke-12pk-2",
            collision.state.movements.first { it.productId == "smiths-coke-12pk" }.id,
        )
        assertEquals(1, collision.state.movements.count { it.id == "test-seed-smiths-coke-12pk" })
    }

    @Test
    fun existingProductsAreNeverRemovedOrReplaced() {
        val realProduct = InventoryProduct(
            id = "shop-item",
            name = "Paper towels",
            sku = "PT-001",
            location = "Aisle 4",
            onHand = 7,
        )
        val alreadySeeded = InventoryState(
            products = SmithsWoodsCrossSeed.sampleProducts(),
            movements = listOf(sampleMovement(id = "historical")),
            approvalPolicy = InventoryApprovalPolicy(absoluteThreshold = 4, percentThreshold = 15),
        )
        val realInventory = InventoryState(
            products = listOf(realProduct),
            movements = listOf(sampleMovement(id = "real-movement", productId = realProduct.id)),
            approvalPolicy = InventoryApprovalPolicy(absoluteThreshold = 8, percentThreshold = 30),
        )
        val partialSeed = InventoryState(
            products = SmithsWoodsCrossSeed.sampleProducts().take(2),
            movements = listOf(sampleMovement(id = "partial-history")),
        )
        val previouslySeededUntagged = InventoryState(
            products = SmithsWoodsCrossSeed.sampleProducts().map { it.copy(isSampleCatalog = false) },
        )

        listOf(false, true).forEach { testMode ->
            listOf(alreadySeeded, realInventory, partialSeed, previouslySeededUntagged).forEach { loaded ->
                val decision = decideTestCatalogSeed(loaded, testCatalogSeedingEnabled = testMode)
                assertFalse(decision.persist)
                assertSame(loaded, decision.state)
                assertEquals(loaded.products, decision.state.products)
                assertEquals(loaded.movements, decision.state.movements)
                assertEquals(loaded.approvalPolicy, decision.state.approvalPolicy)
            }
        }

        assertTrue(alreadySeeded.products.any { it.sku == "META-TEST-POMELO-001" })
        assertEquals(listOf("PT-001"), realInventory.products.map { it.sku })
        assertEquals(2, partialSeed.products.size)
        assertTrue(previouslySeededUntagged.products.none { it.isSampleCatalog })
        assertTrue(previouslySeededUntagged.products.any { it.sku == "SMITHS-COKE-12PK" })
    }

    @Test
    fun sampleCatalogProductsAreExcludedFromCountsExportAndSquarePreview() {
        val sample = SmithsWoodsCrossSeed.sampleProducts()
        val coke = sample.first { it.sku == "SMITHS-COKE-12PK" }
        val pomelo = sample.first { it.sku == "META-TEST-POMELO-001" }
        val real = InventoryProduct(
            id = "shop-item",
            name = "Paper towels",
            sku = "PT-001",
            location = "Aisle 4",
            onHand = 7,
        )
        val products = sample + real

        assertTrue(sample.all { it.isSampleCatalog })
        assertEquals(listOf(real), productsEligibleForOfficialInventory(products))

        val seededState = InventoryState(products = listOf(coke, pomelo, real))
        val request = InventoryChangeRequest(
            coke.id, InventoryOperation.SET_ON_HAND, 4, coke.onHand, coke.location, "Physical count",
        )
        assertIs<InventorySubmissionResult.Rejected>(
            submitInventoryChange(seededState, request, true, "approval", "move", "staff", InventorySource.MANUAL, 10L),
        )
        assertIs<InventoryResult.Rejected>(
            confirmInventoryChange(seededState, request, true, "move", "staff", InventorySource.MANUAL, 10L),
        )
        assertTrue(previewInventoryChange(seededState, request).isFailure)
        assertEquals(coke.onHand, seededState.products.first { it.id == coke.id }.onHand)
        assertTrue(seededState.movements.isEmpty())

        val squareCoke = SquareCatalogVariation(
            "sq-coke", "sq-item-coke", "Coca-Cola 12-pack", null, "SMITHS-COKE-12PK",
            null, "sq-loc", "Aisle", null, 6,
        )
        val squareReal = SquareCatalogVariation(
            "sq-pt", "sq-item-pt", "Paper towels", null, "PT-001",
            null, "sq-loc", "Aisle 4", null, 3,
        )
        val decisions = previewSquareCatalogImport(products, listOf(squareCoke, squareReal))
        assertEquals(SquareImportAction.CREATE, decisions.first { it.candidate.sku == "SMITHS-COKE-12PK" }.action)
        assertEquals(null, decisions.first { it.candidate.sku == "SMITHS-COKE-12PK" }.matchedLocalProductId)
        assertEquals(SquareImportAction.UPDATE_MATCHED, decisions.first { it.candidate.sku == "PT-001" }.action)
        assertEquals(real.id, decisions.first { it.candidate.sku == "PT-001" }.matchedLocalProductId)
    }

    @Test
    fun seedCatalogFileStillContainsTheTestItems() {
        val skus = SmithsWoodsCrossSeed.sampleProducts().map { it.sku }
        assertTrue(skus.contains("META-TEST-POMELO-001"))
        assertTrue(skus.contains("META-TEST-CONTACT-SOLUTION-001"))
        assertTrue(skus.contains("SMITHS-COKE-12PK"))
    }

    private fun sampleMovement(
        id: String,
        productId: String = "shop-item",
    ) = InventoryMovement(
        id = id,
        productId = productId,
        operation = InventoryOperation.SET_ON_HAND,
        quantity = 7,
        previousQuantity = 0,
        newQuantity = 7,
        delta = 7,
        location = "Aisle 4",
        reason = "Physical count",
        actorId = "local-device-user",
        source = InventorySource.MANUAL,
        occurredAtEpochMillis = 1_700_000_000_000L,
    )
}
