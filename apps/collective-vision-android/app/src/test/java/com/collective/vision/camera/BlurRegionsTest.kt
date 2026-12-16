package com.collective.vision.camera

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertTrue
import org.junit.Test

class BlurRegionsTest {
    private val converter = I420FrameConverter()

    @Test
    fun badInputThrowsAndLeavesTheBufferUntouched() {
        val pixels = IntArray(4) { 0xFF112233.toInt() }
        val original = pixels.copyOf()
        assertThrows(IllegalArgumentException::class.java) {
            converter.blurRegions(pixels, 0, 2, emptyList())
        }
        assertThrows(IllegalArgumentException::class.java) {
            converter.blurRegions(pixels, 3, 3, emptyList())
        }
        assertThrows(IllegalArgumentException::class.java) {
            converter.blurRegions(pixels, -1, 4, emptyList())
        }
        assertThrows(IllegalArgumentException::class.java) {
            converter.blurRegions(
                IntArray(16),
                4,
                4,
                listOf(BlurRegion(PixelBox(0, 0, 4, 4), faceWidthPx = 0)),
            )
        }
        assertArrayEquals(original, pixels)
    }

    @Test
    fun boxOutsideTheImageDoesNotSmearAnEdgeStrip() {
        val width = 8
        val height = 8
        val pixels = IntArray(width * height) { index -> 0xFF000000.toInt() or index }
        val rightEdge = (0 until height).map { pixels[it * width + (width - 1)] }
        val leftEdge = (0 until height).map { pixels[it * width] }
        val original = pixels.copyOf()

        val outsideRight = converter.blurRegions(
            pixels,
            width,
            height,
            listOf(BlurRegion(PixelBox(width + 2, 0, width + 30, height), faceWidthPx = 40)),
        )
        val outsideLeft = converter.blurRegions(
            pixels,
            width,
            height,
            listOf(BlurRegion(PixelBox(-40, 0, -1, height), faceWidthPx = 40)),
        )

        assertNotSame(pixels, outsideRight)
        assertNotSame(pixels, outsideLeft)
        assertArrayEquals(original, pixels)
        assertArrayEquals(original, outsideRight)
        assertArrayEquals(original, outsideLeft)
        assertEquals(rightEdge, (0 until height).map { outsideRight[it * width + (width - 1)] })
        assertEquals(leftEdge, (0 until height).map { outsideLeft[it * width] })
    }

    @Test
    fun partialBoxBlursOnlyTheIntersection() {
        val width = 10
        val height = 8
        val pixels = IntArray(width * height) { index -> 0xFF000000.toInt() or (index * 3) }
        val original = pixels.copyOf()
        val output = converter.blurRegions(
            pixels,
            width,
            height,
            listOf(BlurRegion(PixelBox(-4, 2, 3, 6), faceWidthPx = 32)),
        )

        assertArrayEquals(original, pixels)
        for (y in 0 until height) {
            for (x in 0 until width) {
                val index = y * width + x
                val inside = x in 0 until 3 && y in 2 until 6
                if (!inside) {
                    assertEquals(original[index], output[index])
                }
            }
        }
        assertFalse(output.copyOfRange(2 * width, 2 * width + 3).contentEquals(original.copyOfRange(2 * width, 2 * width + 3)))
    }

    @Test
    fun blurWritesACopyAndSurvivesReuseOfTheSource() {
        val width = 32
        val height = 32
        val scratch = IntArray(width * height) { index ->
            val x = index % width
            if ((x / 16) % 2 == 0) 0xFFFF0000.toInt() else 0xFF0000FF.toInt()
        }
        val snapshot = scratch.copyOf()
        val output = converter.blurRegions(
            scratch,
            width,
            height,
            listOf(BlurRegion(PixelBox(0, 0, width, height), faceWidthPx = 128)),
        )
        assertNotSame(scratch, output)
        assertArrayEquals(snapshot, scratch)
        scratch.fill(0xFF00FF00.toInt())
        assertTrue(output.none { it == 0xFF00FF00.toInt() })
        assertEquals(output[0], output[15])
        assertEquals(0xFFFF0000.toInt(), output[0])
        assertEquals(0xFF0000FF.toInt(), output[16])
    }

    @Test
    fun blockSizeTracksFaceWidthAndNeverDropsBelowSixteen() {
        assertEquals(16, faceBlurBlockSize(16))
        assertEquals(16, faceBlurBlockSize(40))
        assertEquals(16, faceBlurBlockSize(127))
        assertEquals(20, faceBlurBlockSize(160))

        val narrow = blurredChannel(faceWidthPx = 40, regionWidth = 40)
        assertEquals(7, narrow)
        val wide = blurredChannel(faceWidthPx = 160, regionWidth = 40)
        assertEquals(9, wide)
    }

    @Test
    fun emptyRegionListReturnsAnEqualCopy() {
        val pixels = IntArray(6) { 0xFFABCDEF.toInt() }
        val output = converter.blurRegions(pixels, 2, 3, emptyList())
        assertNotSame(pixels, output)
        assertArrayEquals(pixels, output)
    }

    @Test
    fun paddingIsAtLeastTwentyFivePercentOnEachSide() {
        val box = PixelBox(100, 100, 180, 200)
        val padded = padFaceBox(box)
        val padX = box.left - padded.left
        val padY = box.top - padded.top
        assertTrue(padX >= (box.width * MIN_FACE_PAD_FRACTION).toInt())
        assertTrue(padY >= (box.height * MIN_FACE_PAD_FRACTION).toInt())
        assertEquals(box.left - padX, padded.left)
        assertEquals(box.right + padX, padded.right)
        assertEquals(box.top - padY, padded.top)
        assertEquals(box.bottom + padY, padded.bottom)
    }

    private fun blurredChannel(faceWidthPx: Int, regionWidth: Int): Int {
        val height = 16
        val pixels = IntArray(regionWidth * height)
        for (y in 0 until height) {
            for (x in 0 until regionWidth) {
                pixels[y * regionWidth + x] = 0xFF000000.toInt() or (x shl 16) or (x shl 8) or x
            }
        }
        val output = converter.blurRegions(
            pixels,
            regionWidth,
            height,
            listOf(BlurRegion(PixelBox(0, 0, regionWidth, height), faceWidthPx = faceWidthPx)),
        )
        return output[0] and 0xff
    }

    private fun assertThrows(type: Class<out Throwable>, body: () -> Unit) {
        try {
            body()
        } catch (error: Throwable) {
            assertTrue(type.isInstance(error))
            return
        }
        throw AssertionError("expected ${type.simpleName}")
    }
}
