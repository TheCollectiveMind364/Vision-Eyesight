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
        val black = I420FrameConverter().toArgb(
            2, 2, ByteBuffer.wrap(byteArrayOf(16, 16, 16, 16, 128.toByte(), 128.toByte()))
        )
        assertArrayEquals(IntArray(4) { 0xff000000.toInt() }, black)

        val white = I420FrameConverter().toArgb(
            2, 2, ByteBuffer.wrap(byteArrayOf(
                235.toByte(), 235.toByte(), 235.toByte(), 235.toByte(),
                128.toByte(), 128.toByte()
            ))
        )
        assertArrayEquals(IntArray(4) { 0xffffffff.toInt() }, white)
    }

    @Test
    fun usesPlanarChromaInUThenVOrder() {
        // Strong red chroma: U is low and V is high in I420's Y, U, V layout.
        val red = I420FrameConverter().toArgb(
            2, 2, ByteBuffer.wrap(byteArrayOf(
                128.toByte(), 128.toByte(), 128.toByte(), 128.toByte(),
                90.toByte(), 240.toByte()
            ))
        )
        assertArrayEquals(IntArray(4) { 0xffff3636.toInt() }, red)

        // Swapping U and V produces a blue-dominant result, not the same frame.
        val blue = I420FrameConverter().toArgb(
            2, 2, ByteBuffer.wrap(byteArrayOf(
                128.toByte(), 128.toByte(), 128.toByte(), 128.toByte(),
                240.toByte(), 90.toByte()
            ))
        )
        // BT.601 limited-range conversion for Y=128, U=240, V=90 yields R=70, G=118, B=255.
        assertArrayEquals(IntArray(4) { 0xff4676ff.toInt() }, blue)
    }

    @Test
    fun convertsOnlyTheRemainingBytesOfASlicedBuffer() {
        val backing = ByteBuffer.wrap(byteArrayOf(
            99, 99, 16, 16, 16, 16, 128.toByte(), 128.toByte(), 99
        ))
        backing.position(2)
        backing.limit(8)
        val frame = I420FrameConverter().toArgb(2, 2, backing)
        assertArrayEquals(IntArray(4) { 0xff000000.toInt() }, frame)
        assertEquals(2, backing.position())
    }

    @Test
    fun rejectsOddDimensionsAndNonExactBufferSizes() {
        assertNull(I420FrameConverter().toArgb(1, 2, ByteBuffer.allocate(3)))
        assertNull(I420FrameConverter().toArgb(2, 2, ByteBuffer.allocate(5)))
        assertNull(I420FrameConverter().toArgb(2, 2, ByteBuffer.allocate(7)))
    }

    @Test
    fun doesNotChangeSourceBufferPosition() {
        val source = ByteBuffer.wrap(byteArrayOf(99, 16, 16, 16, 16, 128.toByte(), 128.toByte()))
        source.position(1)
        I420FrameConverter().toArgb(2, 2, source)
        assertEquals(1, source.position())
    }
}
