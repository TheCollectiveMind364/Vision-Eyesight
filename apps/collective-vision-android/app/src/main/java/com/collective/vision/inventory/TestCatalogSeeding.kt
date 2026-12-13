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

/** Missing preference means off. An explicit stored value is used as stored. */
fun readTestCatalogSeedingEnabled(storedValue: Boolean?): Boolean =
    storedValue ?: DEFAULT_TEST_CATALOG_SEEDING_ENABLED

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
): TestCatalogSeedDecision {
    if (!testCatalogSeedingEnabled || loaded.products.isNotEmpty()) {
        return TestCatalogSeedDecision(state = loaded, persist = false)
    }
    return TestCatalogSeedDecision(
        state = loaded.copy(products = sampleProducts.map { it.copy(isSampleCatalog = true) }),
        persist = true,
    )
}
