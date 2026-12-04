package com.collective.vision.camera

import java.nio.ByteBuffer
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Test

class I420FrameConverterTest {
    @Test
    fun convertsNeutralBlackAndWhitePixels() {
        val converter = I420FrameConverter()
        // 2x2 I420: four Y samples, then one U and one V sample.
        val black = converter.toArgb(
            2, 2, ByteBuffer.wrap(byteArrayOf(16, 16, 16, 16, 128.toByte(), 128.toByte()))
        )
        assertArrayEquals(IntArray(4) { 0xff000000.toInt() }, black)

        val white = converter.toArgb(
            2, 2, ByteBuffer.wrap(byteArrayOf(
                235.toByte(), 235.toByte(), 235.toByte(), 235.toByte(),
                128.toByte(), 128.toByte()
            ))
        )
        assertArrayEquals(IntArray(4) { 0xffffffff.toInt() }, white)
    }

    @Test
    fun rejectsOddDimensionsAndNonExactBufferSizes() {
        val converter = I420FrameConverter()
        assertNull(converter.toArgb(1, 2, ByteBuffer.allocate(3)))
        assertNull(converter.toArgb(2, 2, ByteBuffer.allocate(5)))
        assertNull(converter.toArgb(2, 2, ByteBuffer.allocate(7)))
    }

    @Test
    fun doesNotChangeSourceBufferPosition() {
        val converter = I420FrameConverter()
        val source = ByteBuffer.wrap(byteArrayOf(99, 16, 16, 16, 16, 128.toByte(), 128.toByte()))
        source.position(1)
        converter.toArgb(2, 2, source)
        assertEquals(1, source.position())
    }

    @Test
    fun reusesFrameSizedScratchPixelArray() {
        val converter = I420FrameConverter()
        val blackFrame = ByteBuffer.wrap(byteArrayOf(16, 16, 16, 16, 128.toByte(), 128.toByte()))
        val whiteFrame = ByteBuffer.wrap(byteArrayOf(
            235.toByte(), 235.toByte(), 235.toByte(), 235.toByte(),
            128.toByte(), 128.toByte()
        ))

        val first = converter.toArgb(2, 2, blackFrame)
        val second = converter.toArgb(2, 2, whiteFrame)

        assertSame(first, second)
        assertArrayEquals(IntArray(4) { 0xffffffff.toInt() }, second)
    }
}
