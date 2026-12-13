package com.collective.vision.inventory

import android.content.Context

/**
 * Device preference for sample-catalog test mode.
 *
 * The key is separate from the saved inventory snapshot, so changing the flag
 * does not rewrite product records. Absent key means off.
 */
class InventoryTestModeStore(context: Context) {
    private val preferences = context.applicationContext.getSharedPreferences(
        TEST_CATALOG_SEEDING_PREFERENCE_NAME,
        Context.MODE_PRIVATE,
    )

    fun isEnabled(): Boolean = readTestCatalogSeedingEnabled(
        if (preferences.contains(TEST_CATALOG_SEEDING_PREFERENCE_KEY)) {
            preferences.getBoolean(TEST_CATALOG_SEEDING_PREFERENCE_KEY, false)
        } else {
            null
        },
    )

    fun setEnabled(enabled: Boolean) {
        check(
            preferences.edit()
                .putBoolean(TEST_CATALOG_SEEDING_PREFERENCE_KEY, enabled)
                .commit(),
        ) {
            "Test mode could not be saved on this device."
        }
    }
}
