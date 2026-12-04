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
}
