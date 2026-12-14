package com.collective.vision.camera

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class FaceBoxRotationTest {
    @Test
    fun glassesAndLabelPhotosPassUprightRotation() {
        // DAT VideoFrame has no rotation field. ImageDecoder applies EXIF before pixels are read.
        assertEquals(0, FrameOrientation.glassesStreamDegrees())
        assertEquals(0, FrameOrientation.labelPhotoDegrees())
    }

    @Test
    fun uprightBoxesMapBackOntoTheSourceForEveryRightAngle() {
        val source = PixelBox(10, 20, 30, 40)
        assertEquals(source, mapUprightBoxToSource(source, 100, 60, 0))
        for (rotation in listOf(90, 180, 270)) {
            val upright = rotateBoxClockwise(source, 100, 60, rotation)
            val mapped = mapUprightBoxToSource(upright, 100, 60, rotation)
            assertEquals(source, mapped)
        }
    }

    @Test
    fun rotationThatIsNotARightAngleIsRejected() {
        assertThrows(IllegalArgumentException::class.java) {
            normalizeRotation(45)
        }
    }

    private fun rotateBoxClockwise(box: PixelBox, width: Int, height: Int, degrees: Int): PixelBox {
        var current = box
        var w = width
        var h = height
        var steps = degrees / 90
        while (steps > 0) {
            val corners = listOf(
                current.left to current.top,
                current.right - 1 to current.top,
                current.left to current.bottom - 1,
                current.right - 1 to current.bottom - 1,
            ).map { (x, y) -> (h - 1 - y) to x }
            current = PixelBox(
                corners.minOf { it.first },
                corners.minOf { it.second },
                corners.maxOf { it.first } + 1,
                corners.maxOf { it.second } + 1,
            )
            val nextW = h
            h = w
            w = nextW
            steps -= 1
        }
        return current
    }
}
