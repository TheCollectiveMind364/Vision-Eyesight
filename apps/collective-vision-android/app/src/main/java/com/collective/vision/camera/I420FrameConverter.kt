package com.collective.vision.camera

import java.nio.ByteBuffer

/**
 * Converts tightly packed I420 (Y, U, V) bytes into ARGB pixels.
 *
 * Meta DAT's decoded VideoFrame exposes a YUV buffer, but the public Android API guidance
 * available to this implementation does not specify plane layout or row/pixel strides. I420
 * therefore remains an explicit integration assumption that must be validated with MockDevice
 * and supported glasses. Exact byte-count validation rejects padded or alternate layouts rather
 * than silently displaying corrupted frames.
 *
 * This converter is owned by one sequential stream collector. Its byte and pixel scratch arrays
 * are reused between frames to avoid allocating two full-frame arrays at camera frame rate.
 *
 * Privacy: [FramePrivacyGate] calls [blurRegions] on a copy of these pixels before display
 * or OCR. This method returns the reused scratch array, so callers must not keep it and
 * should clear it after the gate has copied. The converter does not upload pixels.
 * Bundled ML Kit face detection, used by the gate, may send usage metrics (not images)
 * to Google. That telemetry is an open owner decision and is not disabled here.
 */
internal class I420FrameConverter {
    private var byteScratch = ByteArray(0)
    private var pixelScratch = IntArray(0)

    fun toArgb(width: Int, height: Int, source: ByteBuffer): IntArray? {
        if (width <= 0 || height <= 0 || width % 2 != 0 || height % 2 != 0) return null
        val pixelCount = width.toLong() * height.toLong()
        val expectedBytes = pixelCount + pixelCount / 2L
        if (expectedBytes > Int.MAX_VALUE || source.remaining().toLong() != expectedBytes) return null

        val ySize = pixelCount.toInt()
        val byteCount = expectedBytes.toInt()
        if (byteScratch.size != byteCount) byteScratch = ByteArray(byteCount)
        if (pixelScratch.size != ySize) pixelScratch = IntArray(ySize)

        source.duplicate().get(byteScratch, 0, byteCount)

        val chromaSize = ySize / 4
        val uStart = ySize
        val vStart = ySize + chromaSize

        for (row in 0 until height) {
            val chromaRow = (row / 2) * (width / 2)
            for (column in 0 until width) {
                val y = (byteScratch[row * width + column].toInt() and 0xff) - 16
                val u = (byteScratch[uStart + chromaRow + column / 2].toInt() and 0xff) - 128
                val v = (byteScratch[vStart + chromaRow + column / 2].toInt() and 0xff) - 128
                val luminance = y.coerceAtLeast(0) * 1192
                val red = ((luminance + 1634 * v + 512) shr 10).coerceIn(0, 255)
                val green = ((luminance - 833 * v - 400 * u + 512) shr 10).coerceIn(0, 255)
                val blue = ((luminance + 2066 * u + 512) shr 10).coerceIn(0, 255)
                pixelScratch[row * width + column] =
                    (0xff shl 24) or (red shl 16) or (green shl 8) or blue
            }
        }
        return pixelScratch
    }

    /**
     * Returns a new ARGB array with [regions] replaced by coarse block averages.
     *
     * The input array is never modified. Glasses preview reuses the array returned by
     * [toArgb], so blurring it in place would corrupt the next frame and could publish
     * the raw samples if a later caller still held that array.
     *
     * Bad input throws. It does not return [pixels] unchanged. A region that misses the
     * image is skipped; it is not clamped onto a one-pixel edge strip.
     * Block size comes from [faceBlurBlockSize] of [BlurRegion.faceWidthPx].
     */
    fun blurRegions(pixels: IntArray, width: Int, height: Int, regions: List<BlurRegion>): IntArray {
        val expected = width.toLong() * height.toLong()
        if (width <= 0 || height <= 0 || expected > Int.MAX_VALUE || pixels.size.toLong() != expected) {
            throw IllegalArgumentException("frame buffer does not match its dimensions")
        }
        val work = ArrayList<Pair<PixelBox, Int>>(regions.size)
        for (region in regions) {
            val block = faceBlurBlockSize(region.faceWidthPx)
            if (block < MIN_BLUR_BLOCK_PX) {
                throw IllegalArgumentException("block size is below $MIN_BLUR_BLOCK_PX")
            }
            val clipped = clipToImage(region.bounds, width, height) ?: continue
            work.add(clipped to block)
        }
        val output = pixels.copyOf()
        for ((clipped, block) in work) {
            pixelate(output, width, clipped, block)
        }
        return output
    }

    private fun pixelate(
        pixels: IntArray,
        width: Int,
        region: PixelBox,
        blockSize: Int,
    ) {
        var y = region.top
        while (y < region.bottom) {
            val yEnd = minOf(y + blockSize, region.bottom)
            var x = region.left
            while (x < region.right) {
                val xEnd = minOf(x + blockSize, region.right)
                var sumR = 0L
                var sumG = 0L
                var sumB = 0L
                var count = 0
                for (yy in y until yEnd) {
                    val row = yy * width
                    for (xx in x until xEnd) {
                        val pixel = pixels[row + xx]
                        sumR += (pixel shr 16) and 0xff
                        sumG += (pixel shr 8) and 0xff
                        sumB += pixel and 0xff
                        count++
                    }
                }
                if (count <= 0) throw IllegalArgumentException("blur block was empty")
                val average = (0xff shl 24) or
                    ((sumR / count).toInt() shl 16) or
                    ((sumG / count).toInt() shl 8) or
                    (sumB / count).toInt()
                for (yy in y until yEnd) {
                    val row = yy * width
                    for (xx in x until xEnd) {
                        pixels[row + xx] = average
                    }
                }
                x += blockSize
            }
            y += blockSize
        }
    }
}
