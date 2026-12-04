package com.collective.vision.camera

import java.nio.ByteBuffer
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class I420FrameConverterTest {
    @Test
    fun convertsNeutralBlackAndWhitePixels() {
        // 2x2 I420: four Y samples, then one U and one V sample.
        val black = I420FrameConverter.toArgb(
            2, 2, ByteBuffer.wrap(byteArrayOf(16, 16, 16, 16, 128.toByte(), 128.toByte()))
        )
        assertArrayEquals(IntArray(4) { 0xff000000.toInt() }, black)

        val white = I420FrameConverter.toArgb(
            2, 2, ByteBuffer.wrap(byteArrayOf(
                235.toByte(), 235.toByte(), 235.toByte(), 235.toByte(),
                128.toByte(), 128.toByte()
            ))
        )
        assertArrayEquals(IntArray(4) { 0xffffffff.toInt() }, white)
    }

    @Test
    fun rejectsOddDimensionsAndNonExactBufferSizes() {
        assertNull(I420FrameConverter.toArgb(1, 2, ByteBuffer.allocate(3)))
        assertNull(I420FrameConverter.toArgb(2, 2, ByteBuffer.allocate(5)))
        assertNull(I420FrameConverter.toArgb(2, 2, ByteBuffer.allocate(7)))
    }

    @Test
    fun doesNotChangeSourceBufferPosition() {
        val source = ByteBuffer.wrap(byteArrayOf(99, 16, 16, 16, 16, 128.toByte(), 128.toByte()))
        source.position(1)
        I420FrameConverter.toArgb(2, 2, source)
        assertEquals(1, source.position())
    }
}
