package com.collective.vision.inventory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class CountLocationContextTest {
    @Test fun accurateFixProducesOnlyCoarseAreaKey() {
        val context = CountLocationContextFactory.fromFix(32.7157, -117.1611, 20f, 1000L)
        assertTrue(context.isUsable)
        assertTrue(context.areaKey!!.startsWith("cell:"))
        assertFalse(context.areaKey!!.contains("32.7157"))
        assertEquals(1000L, context.capturedAtEpochMillis)
    }

    @Test fun inaccurateOrMissingFixFallsBackToCameraOnly() {
        assertFalse(CountLocationContextFactory.fromFix(32.7, -117.1, 100f, 1000L).isUsable)
        assertFalse(CountLocationContextFactory.fromFix(null, null, null, 1000L).isUsable)
    }

    @Test fun invalidCoordinatesAreRejected() {
        assertFalse(CountLocationContextFactory.fromFix(91.0, 0.0, 5f, 1000L).isUsable)
        assertFalse(CountLocationContextFactory.fromFix(0.0, 181.0, 5f, 1000L).isUsable)
    }

    @Test fun nearbyFixesShareCoarseCell() {
        val first = CountLocationContextFactory.fromFix(32.71571, -117.16111, 15f, 1000L)
        val second = CountLocationContextFactory.fromFix(32.71575, -117.16115, 18f, 2000L)
        assertEquals(first.areaKey, second.areaKey)
    }
}
