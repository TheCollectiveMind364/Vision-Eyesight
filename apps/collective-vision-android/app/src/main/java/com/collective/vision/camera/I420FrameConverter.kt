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
 * Privacy: Call blurRegions() on the ARGB result before display or further processing to
 * pixelate detected face bounding boxes. Face detection itself should use an on-device
 * detector (e.g. ML Kit Face Detection) that never uploads frames.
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
     * Pixelates rectangular regions (e.g. detected faces) in an ARGB IntArray.
     * Blocks are averaged and written back so original facial details are destroyed
     * before the frame is displayed or passed downstream. Purely local; no network.
     *
     * [FramePrivacyGate] is the camera pipeline's release point and calls
     * [blurPixelRegions]. This overload remains for Android rects.
     */
    fun blurRegions(pixels: IntArray, width: Int, height: Int, regions: List<android.graphics.Rect>, blockSize: Int = 16) {
        blurPixelRegions(
            pixels,
            width,
            height,
            regions.map { PixelRect(it.left, it.top, it.right, it.bottom) },
            blockSize,
        )
    }

    /**
     * Same pixelation as [blurRegions], addressed with plain coordinates so the
     * camera pipeline and JVM tests do not depend on Android rect stubs.
     */
    fun blurPixelRegions(
        pixels: IntArray,
        width: Int,
        height: Int,
        regions: List<PixelRect>,
        blockSize: Int = 16,
    ) {
        if (pixels.size != width * height || blockSize < 2) return
        for (rect in regions) {
            val left = rect.left.coerceIn(0, width - 1)
            val top = rect.top.coerceIn(0, height - 1)
            val right = rect.right.coerceIn(left + 1, width)
            val bottom = rect.bottom.coerceIn(top + 1, height)
            var by = top
            while (by < bottom) {
                var bx = left
                while (bx < right) {
                    var sumR = 0L; var sumG = 0L; var sumB = 0L; var count = 0
                    val byEnd = minOf(by + blockSize, bottom)
                    val bxEnd = minOf(bx + blockSize, right)
                    for (y in by until byEnd) {
                        for (x in bx until bxEnd) {
                            val p = pixels[y * width + x]
                            sumR += (p shr 16) and 0xff
                            sumG += (p shr 8) and 0xff
                            sumB += p and 0xff
                            count++
                        }
                    }
                    if (count > 0) {
                        val avg = (0xff shl 24) or
                            (((sumR / count).toInt() and 0xff) shl 16) or
                            (((sumG / count).toInt() and 0xff) shl 8) or
                            ((sumB / count).toInt() and 0xff)
                        for (y in by until byEnd) {
                            for (x in bx until bxEnd) {
                                pixels[y * width + x] = avg
                            }
                        }
                    }
                    bx += blockSize
                }
                by += blockSize
            }
        }
    }
}
