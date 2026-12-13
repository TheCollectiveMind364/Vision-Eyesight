package com.collective.vision.camera

/**
 * Maps a camera buffer into the upright pixel space that preview, detection,
 * and OCR share. Blur runs in that space, so a later aspect-fill crop or
 * screen-size change cannot reveal unblurred face pixels.
 *
 * Rotation is clockwise and must be 0, 90, 180, or 270. Horizontal mirror is
 * applied after rotation.
 */
internal object FrameGeometry {
    data class UprightFrame(val pixels: IntArray, val width: Int, val height: Int)

    fun upright(
        pixels: IntArray,
        width: Int,
        height: Int,
        rotationDegrees: Int,
        mirrorHorizontally: Boolean,
    ): UprightFrame {
        require(pixels.size == width * height)
        require(rotationDegrees == 0 || rotationDegrees == 90 || rotationDegrees == 180 || rotationDegrees == 270)
        val rotated = rotateClockwise(pixels, width, height, rotationDegrees)
        if (!mirrorHorizontally) return rotated
        return mirrorHorizontal(rotated)
    }

    /**
     * Image pixel under a view point when the image is drawn with aspect-fill
     * (Android [androidx.compose.ui.layout.ContentScale.Crop]).
     * Returns null when the view point is outside the view.
     */
    fun imagePixelForAspectFill(
        viewX: Double,
        viewY: Double,
        imageWidth: Int,
        imageHeight: Int,
        viewWidth: Int,
        viewHeight: Int,
    ): Pair<Double, Double>? {
        if (imageWidth <= 0 || imageHeight <= 0 || viewWidth <= 0 || viewHeight <= 0) return null
        if (viewX < 0 || viewY < 0 || viewX >= viewWidth || viewY >= viewHeight) return null
        val scale = maxOf(viewWidth.toDouble() / imageWidth, viewHeight.toDouble() / imageHeight)
        val offsetX = (imageWidth * scale - viewWidth) / 2.0
        val offsetY = (imageHeight * scale - viewHeight) / 2.0
        return (viewX + offsetX) / scale to (viewY + offsetY) / scale
    }

    /** Portion of the image visible under aspect-fill, in image pixels. */
    fun aspectFillVisibleRect(
        imageWidth: Int,
        imageHeight: Int,
        viewWidth: Int,
        viewHeight: Int,
    ): DoubleRect? {
        if (imageWidth <= 0 || imageHeight <= 0 || viewWidth <= 0 || viewHeight <= 0) return null
        val scale = maxOf(viewWidth.toDouble() / imageWidth, viewHeight.toDouble() / imageHeight)
        val visibleWidth = viewWidth / scale
        val visibleHeight = viewHeight / scale
        return DoubleRect(
            x = (imageWidth - visibleWidth) / 2.0,
            y = (imageHeight - visibleHeight) / 2.0,
            width = visibleWidth,
            height = visibleHeight,
        )
    }

    private fun rotateClockwise(pixels: IntArray, width: Int, height: Int, degrees: Int): UprightFrame {
        if (degrees == 0) return UprightFrame(pixels.copyOf(), width, height)
        val turns = degrees / 90
        var source = pixels
        var w = width
        var h = height
        repeat(turns) {
            val next = IntArray(source.size)
            for (y in 0 until h) {
                for (x in 0 until w) {
                    val destX = h - 1 - y
                    val destY = x
                    next[destY * h + destX] = source[y * w + x]
                }
            }
            source = next
            val swap = w
            w = h
            h = swap
        }
        return UprightFrame(source, w, h)
    }

    private fun mirrorHorizontal(frame: UprightFrame): UprightFrame {
        val next = IntArray(frame.pixels.size)
        for (y in 0 until frame.height) {
            for (x in 0 until frame.width) {
                next[y * frame.width + (frame.width - 1 - x)] = frame.pixels[y * frame.width + x]
            }
        }
        return UprightFrame(next, frame.width, frame.height)
    }
}

internal data class DoubleRect(
    val x: Double,
    val y: Double,
    val width: Double,
    val height: Double,
) {
    fun contains(px: Double, py: Double): Boolean {
        return px >= x && py >= y && px < x + width && py < y + height
    }
}
