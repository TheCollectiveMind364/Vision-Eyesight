package com.collective.vision.vision

import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class DetectedObjectBoxTest {
    @Test
    fun acceptsNormalizedPhysicalBoundsAndFrameTimestamp() {
        val box = DetectedObjectBox(
            category = "bottle",
            confidence = 0.91f,
            left = 0.1f,
            top = 0.2f,
            width = 0.3f,
            height = 0.4f,
            frameTimestampMs = 1234L,
        )
        assertTrue(box.isValid)
    }

    @Test
    fun rejectsBoxesOutsideNormalizedFrame() {
        val box = DetectedObjectBox(
            category = "bottle",
            confidence = 0.91f,
            left = 0.8f,
            top = 0.2f,
            width = 0.3f,
            height = 0.4f,
            frameTimestampMs = 1234L,
        )
        assertFalse(box.isValid)
    }

    @Test
    fun rejectsInvalidConfidenceAndMissingCategory() {
        val badConfidence = DetectedObjectBox("bottle", 1.2f, 0f, 0f, 0.2f, 0.2f, 1L)
        val missingCategory = DetectedObjectBox("", 0.8f, 0f, 0f, 0.2f, 0.2f, 1L)
        assertFalse(badConfidence.isValid)
        assertFalse(missingCategory.isValid)
    }
}
