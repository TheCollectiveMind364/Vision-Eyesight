package com.collective.vision.camera

import java.nio.ByteBuffer

/**
 * Converts tightly packed I420 (Y, U, V) bytes into ARGB pixels.
 *
 * Meta DAT documents the default decoded frame buffer as YUV, but does not expose row/pixel
 * strides on VideoFrame. I420 is therefore an integration assumption that still requires
 * confirmation against MockDevice and supported glasses. Reject any buffer whose size is not
 * exactly width * height * 3 / 2 rather than silently interpreting padded or alternate layouts.
 */
internal object I420FrameConverter {
    fun toArgb(width: Int, height: Int, source: ByteBuffer): IntArray? {
        if (width <= 0 || height <= 0 || width % 2 != 0 || height % 2 != 0) return null
        val pixelCount = width.toLong() * height.toLong()
        val expectedBytes = pixelCount + pixelCount / 2L
        if (expectedBytes > Int.MAX_VALUE || source.remaining().toLong() != expectedBytes) return null

        val input = source.duplicate()
        val bytes = ByteArray(expectedBytes.toInt())
        input.get(bytes)

        val ySize = pixelCount.toInt()
        val chromaSize = ySize / 4
        val uStart = ySize
        val vStart = ySize + chromaSize
        val pixels = IntArray(ySize)

        for (row in 0 until height) {
            val chromaRow = (row / 2) * (width / 2)
            for (column in 0 until width) {
                val y = (bytes[row * width + column].toInt() and 0xff) - 16
                val u = (bytes[uStart + chromaRow + column / 2].toInt() and 0xff) - 128
                val v = (bytes[vStart + chromaRow + column / 2].toInt() and 0xff) - 128
                val luminance = y.coerceAtLeast(0) * 1192
                // Round to the nearest 8-bit channel value; without the half-step offset,
                // nominal full-range white (Y=235, U=V=128) truncates to 254.
                val red = ((luminance + 1634 * v + 512) shr 10).coerceIn(0, 255)
                val green = ((luminance - 833 * v - 400 * u + 512) shr 10).coerceIn(0, 255)
                val blue = ((luminance + 2066 * u + 512) shr 10).coerceIn(0, 255)
                pixels[row * width + column] =
                    (0xff shl 24) or (red shl 16) or (green shl 8) or blue
            }
        }
        return pixels
    }
}
