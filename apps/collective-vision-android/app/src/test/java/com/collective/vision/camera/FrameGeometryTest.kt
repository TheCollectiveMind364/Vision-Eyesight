package com.collective.vision.camera

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FrameGeometryTest {
    @Test
    fun rotatesAMarkedPixelClockwiseIntoUprightSpace() {
        val width = 2
        val height = 3
        val pixels = intArrayOf(1, 2, 3, 4, 5, 6)
        val turned = FrameGeometry.upright(pixels, width, height, 90, mirrorHorizontally = false)
        assertEquals(3, turned.width)
        assertEquals(2, turned.height)
        // 90 degrees clockwise: source (0, 0) lands at (height - 1, 0).
        assertEquals(1, turned.pixels[2])
        assertEquals(5, turned.pixels[0])
        val half = FrameGeometry.upright(pixels, width, height, 180, mirrorHorizontally = false)
        assertEquals(6, half.pixels[0])
        val mirrored = FrameGeometry.upright(pixels, width, height, 0, mirrorHorizontally = true)
        assertEquals(2, mirrored.pixels[0])
        assertEquals(1, mirrored.pixels[1])
    }

    @Test
    fun aspectFillKeepsTheFaceCenterInsideFoldedAndUnfoldedStandIns() {
        val image = 160
        val faceCenterX = 64.0
        val faceCenterY = 64.0
        for ((viewWidth, viewHeight) in listOf(320 to 693, 690 to 540)) {
            val visible = requireNotNull(
                FrameGeometry.aspectFillVisibleRect(image, image, viewWidth, viewHeight)
            )
            assertTrue(visible.contains(faceCenterX, faceCenterY))
            val mapped = requireNotNull(
                FrameGeometry.imagePixelForAspectFill(
                    viewX = viewWidth / 2.0,
                    viewY = viewHeight / 2.0,
                    imageWidth = image,
                    imageHeight = image,
                    viewWidth = viewWidth,
                    viewHeight = viewHeight,
                )
            )
            assertEquals(image / 2.0, mapped.first, 0.01)
            assertEquals(image / 2.0, mapped.second, 0.01)
            assertTrue(visible.contains(mapped.first, mapped.second))
        }
    }

    @Test
    fun blurRegionsPixelatesAKnownBlock() {
        val pixels = IntArray(16 * 16)
        for (i in pixels.indices) pixels[i] = if (i % 2 == 0) 0xffff0000.toInt() else 0xff0000ff.toInt()
        I420FrameConverter().blurPixelRegions(
            pixels,
            16,
            16,
            listOf(PixelRect(0, 0, 16, 16)),
            blockSize = 16,
        )
        assertTrue(pixels.all { it == pixels[0] })
        assertEquals(0xff7f007f.toInt(), pixels[0])
    }
}
