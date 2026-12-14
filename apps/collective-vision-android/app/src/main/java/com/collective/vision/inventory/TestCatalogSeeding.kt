package com.collective.vision.inventory

/**
 * Opt-in gate for the Smith's Woods Cross sample catalog.
 *
 * [SmithsWoodsCrossSeed] stays in the app as test-catalog data. It is written
 * into the saved inventory snapshot only when test mode is explicitly on and
 * the loaded product list is empty. Test mode defaults to off. A loaded
 * snapshot that already has products is returned unchanged: nothing is removed,
 * replaced, or merged.
 *
 * The preference lives outside the inventory snapshot. See [InventoryTestModeStore].
 */
const val TEST_CATALOG_SEEDING_PREFERENCE_NAME = "collective_inventory_test_mode"
const val TEST_CATALOG_SEEDING_PREFERENCE_KEY = "test_catalog_seeding_enabled"
const val DEFAULT_TEST_CATALOG_SEEDING_ENABLED = false

/**
 * The inventory screen has no signed-in person. Stock edits use the literal
 * "local-device-user", and the manager PIN is only a local label after a
 * separate verification. Seed audit rows use this explicit actor unless the
 * caller passes the verified local manager label.
 */
const val TEST_SEED_ACTOR_ID = "local-device/test-mode"
const val TEST_SEED_MOVEMENT_REASON =
    "Sample catalog loaded by test mode. This is not an official stock count."

/** Missing preference means off. An explicit stored value is used as stored. */
fun readTestCatalogSeedingEnabled(storedValue: Boolean?): Boolean =
    storedValue ?: DEFAULT_TEST_CATALOG_SEEDING_ENABLED

enum class TestModeToggleResult { ALLOWED, PIN_REQUIRED, PIN_REJECTED }

/**
 * Changing test mode requires the enrolled device manager PIN.
 * That PIN is a local offline verifier, not a server account.
 * With no PIN enrolled, the mode cannot change, so the default stays off.
 */
fun decideTestModeToggle(
    managerPinEnrolled: Boolean,
    managerPinAccepted: Boolean,
): TestModeToggleResult {
    if (!managerPinEnrolled) return TestModeToggleResult.PIN_REQUIRED
    if (!managerPinAccepted) return TestModeToggleResult.PIN_REJECTED
    return TestModeToggleResult.ALLOWED
}

/**
 * What to do with a loaded inventory snapshot.
 *
 * [persist] is true only for the empty-store seed path. Callers write that
 * snapshot. Every other result keeps [state] as the loaded object and must not
 * write.
 */
data class TestCatalogSeedDecision(
    val state: InventoryState,
    val persist: Boolean,
)

fun decideTestCatalogSeed(
    loaded: InventoryState,
    testCatalogSeedingEnabled: Boolean,
    sampleProducts: List<InventoryProduct> = SmithsWoodsCrossSeed.sampleProducts(),
    seedOccurredAtEpochMillis: Long = 0L,
    seedActorId: String = TEST_SEED_ACTOR_ID,
    seedMovementId: (InventoryProduct) -> String = { product -> "test-seed-${product.id}" },
): TestCatalogSeedDecision {
    if (!testCatalogSeedingEnabled || loaded.products.isNotEmpty()) {
        return TestCatalogSeedDecision(state = loaded, persist = false)
    }
    require(seedOccurredAtEpochMillis >= 0) { "Seed timestamp cannot be negative." }
    val actor = seedActorId.trim().ifEmpty { TEST_SEED_ACTOR_ID }
    val tagged = sampleProducts.map { it.copy(isSampleCatalog = true) }
    val usedIds = loaded.movements.map { it.id }.toMutableSet()
    val seedMovements = tagged.map { product ->
        val preferred = seedMovementId(product).trim().ifEmpty { "test-seed-${product.id}" }
        var id = preferred
        var suffix = 2
        while (!usedIds.add(id)) {
            id = "$preferred-$suffix"
            suffix += 1
        }
        InventoryMovement(
            id = id,
            productId = product.id,
            operation = InventoryOperation.SET_ON_HAND,
            quantity = product.onHand,
            previousQuantity = 0,
            newQuantity = product.onHand,
            delta = product.onHand,
            location = product.location,
            reason = TEST_SEED_MOVEMENT_REASON,
            actorId = actor,
            source = InventorySource.TEST_SEED,
            occurredAtEpochMillis = seedOccurredAtEpochMillis,
        )
    }
    return TestCatalogSeedDecision(
        state = loaded.copy(
            products = tagged,
            movements = loaded.movements + seedMovements,
        ),
        persist = true,
    )
}
