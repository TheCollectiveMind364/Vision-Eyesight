package com.collective.vision.inventory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ProductLabelTextRecognizerTest {
    @Test
    fun normalizesBoundsRelativeToImage() {
        val line = normalizedProductLabelLine(
            text = "Sparkling Water",
            left = 100,
            top = 50,
            width = 200,
            height = 40,
            imageWidth = 1000,
            imageHeight = 500,
        )

        requireNotNull(line)
        assertEquals("Sparkling Water", line.text)
        assertEquals(0.1f, line.x, 0.0001f)
        assertEquals(0.1f, line.y, 0.0001f)
        assertEquals(0.2f, line.width, 0.0001f)
        assertEquals(0.08f, line.height, 0.0001f)
    }

    @Test
    fun rejectsInvalidImageDimensionsAndEmptyText() {
        assertNull(normalizedProductLabelLine("label", 0, 0, 1, 1, 0, 10))
        assertNull(normalizedProductLabelLine(" ", 0, 0, 1, 1, 10, 10))
        assertNull(normalizedProductLabelLine("label", 0, 0, 0, 1, 10, 10))
    }

    @Test
    fun clampsBoundsToImageRange() {
        val line = normalizedProductLabelLine(
            text = "edge",
            left = 900,
            top = 450,
            width = 300,
            height = 100,
            imageWidth = 1000,
            imageHeight = 500,
        )

        requireNotNull(line)
        assertEquals(0.9f, line.x, 0.0001f)
        assertEquals(0.9f, line.y, 0.0001f)
        assertEquals(0.1f, line.width, 0.0001f)
        assertEquals(0.1f, line.height, 0.0001f)
    }
}
