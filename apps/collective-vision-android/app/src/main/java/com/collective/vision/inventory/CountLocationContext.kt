package com.collective.vision.inventory

import kotlin.math.floor

/**
 * Coarse, ephemeral location context for an active count session.
 * Raw coordinates are converted immediately to a coarse cell and are not retained.
 */
data class CountLocationContext(
    val areaKey: String?,
    val accuracyMeters: Float?,
    val capturedAtEpochMillis: Long,
) {
    val isUsable: Boolean get() = areaKey != null
}

object CountLocationContextFactory {
    /** GPS worse than this is ignored; indoor drift must never block counting. */
    const val MAX_ACCURACY_METERS = 75f

    /**
     * Uses a coarse ~100 m cell. Null/poor fixes produce camera-only context.
     * Call only while a user-started count session is foreground-active.
     */
    fun fromFix(
        latitude: Double?,
        longitude: Double?,
        accuracyMeters: Float?,
        capturedAtEpochMillis: Long,
    ): CountLocationContext {
        if (latitude == null || longitude == null ||
            accuracyMeters == null || !accuracyMeters.isFinite() ||
            accuracyMeters < 0f || accuracyMeters > MAX_ACCURACY_METERS ||
            !latitude.isFinite() || !longitude.isFinite() ||
            latitude !in -90.0..90.0 || longitude !in -180.0..180.0
        ) {
            return CountLocationContext(null, accuracyMeters, capturedAtEpochMillis)
        }

        // 0.001 degree cells are deliberately coarse; these are context labels, not navigation.
        val latCell = floor(latitude * 1000.0).toInt()
        val lonCell = floor(longitude * 1000.0).toInt()
        return CountLocationContext("cell:$latCell:$lonCell", accuracyMeters, capturedAtEpochMillis)
    }
}
