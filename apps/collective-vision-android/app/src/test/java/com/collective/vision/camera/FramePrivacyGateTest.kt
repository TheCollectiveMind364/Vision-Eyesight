package com.collective.vision.camera

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertTrue
import org.junit.Test

class FramePrivacyGateTest {
    private val canary = SyntheticFaceFixtures.canaryFrame()

    @Test
    fun invalidFrameIsBlackedOutAndNotPassedToTheDetector() {
        val finder = ScriptedFaceFinder(canary)
        val gate = gate(finder, passingCanary = true)
        val pixels = intArrayOf(0xFFFF0000.toInt(), 0xFF00FF00.toInt(), 0xFF0000FF.toInt())
        val decision = gate.release(pixels, 2, 2, nowMs = 0L)
        val withheld = decision as FrameRelease.Withheld
        assertEquals(WithholdReason.INVALID_FRAME, withheld.reason)
        assertEquals(0, finder.frameCalls)
        val black = requireNotNull(withheld.blackPixels)
        assertNotSame(pixels, black)
        assertTrue(black.all { it == OPAQUE_BLACK })
        assertEquals(0xFFFF0000.toInt(), pixels[0])
    }

    @Test
    fun emptyFaceListReleasesACopyWithoutBlur() {
        val finder = ScriptedFaceFinder(canary)
        val gate = gate(finder, passingCanary = true)
        val pixels = IntArray(16) { 0xFF224466.toInt() }
        val decision = gate.release(pixels, 4, 4, nowMs = 0L) as FrameRelease.Released
        assertNotSame(pixels, decision.frame.pixels)
        assertArrayEquals(pixels, decision.frame.pixels)
        assertEquals(1, finder.frameCalls)
    }

    @Test
    fun detectedFaceBlursACopyIncludingPaddingAndLeavesTheSource() {
        val finder = ScriptedFaceFinder(canary)
        finder.frameFaces = listOf(PixelBox(32, 32, 48, 48))
        val gate = gate(finder, passingCanary = true)
        val pixels = IntArray(80 * 80) { OPAQUE_BLACK or 0x111111 }
        pixels[32 * 80 + 30] = 0xFFEEEEEE.toInt()
        val original = pixels.copyOf()
        val decision = gate.release(pixels, 80, 80, nowMs = 0L) as FrameRelease.Released
        assertArrayEquals(original, pixels)
        assertNotSame(pixels, decision.frame.pixels)
        assertEquals(original[0], decision.frame.pixels[0])
        assertTrue(decision.frame.pixels[32 * 80 + 30] != 0xFFEEEEEE.toInt())
    }

    @Test
    fun detectorFailureTimeoutCancellationAndNotReadyDoNotReturnTheRawFrame() {
        val pixels = IntArray(16) { 0xFFABCDEF.toInt() }
        assertWithheld(pixels, FaceGateDetectException(), WithholdReason.DETECTION_FAILED, black = false)
        assertWithheld(pixels, FaceGateTimeoutException(), WithholdReason.TIMED_OUT, black = false)
        assertWithheld(pixels, FaceGateCancelledException(), WithholdReason.CANCELLED, black = false)
        assertWithheld(pixels, java.util.concurrent.CancellationException("task"), WithholdReason.CANCELLED, black = false)
        assertWithheld(pixels, FaceGateNotReadyException(), WithholdReason.DETECTOR_NOT_READY, black = true)
        assertWithheld(pixels, IllegalStateException("detector"), WithholdReason.DETECTION_FAILED, black = false)
    }

    @Test
    fun canaryFailureWithholdsUntilALaterCanaryPasses() {
        var now = 1_000L
        val finder = ScriptedFaceFinder(canary)
        finder.canaryFaces = emptyList()
        val gate = FramePrivacyGate(finder, canary, clock = { now })
        val pixels = IntArray(16) { 0xFF010101.toInt() }

        val failed = gate.release(pixels, 4, 4, nowMs = now) as FrameRelease.Withheld
        assertEquals(WithholdReason.CANARY_FAILED, failed.reason)
        assertTrue(requireNotNull(failed.blackPixels).all { it == OPAQUE_BLACK })
        assertEquals(0xFF010101.toInt(), pixels[0])
        assertEquals(0, finder.frameCalls)

        val retried = gate.release(pixels, 4, 4, nowMs = now) as FrameRelease.Withheld
        assertEquals(WithholdReason.CANARY_FAILED, retried.reason)
        assertEquals(2, finder.canaryCalls)

        finder.canaryFaces = listOf(canary.expectedFace)
        val passed = gate.release(pixels, 4, 4, nowMs = now)
        assertTrue(passed is FrameRelease.Released)
        assertEquals(1, finder.frameCalls)

        val callsAfterPass = finder.canaryCalls
        now += 1_000L
        gate.release(pixels, 4, 4, nowMs = now)
        assertEquals(callsAfterPass, finder.canaryCalls)

        now += CANARY_INTERVAL_MS
        finder.canaryFaces = emptyList()
        val expired = gate.release(pixels, 4, 4, nowMs = now) as FrameRelease.Withheld
        assertEquals(WithholdReason.CANARY_FAILED, expired.reason)
        assertTrue(expired.blackPixels != null)
    }

    @Test
    fun notReadyCanaryStaysFailClosedUntilItPasses() {
        var now = 0L
        val finder = ScriptedFaceFinder(canary)
        finder.canaryFailure = FaceGateNotReadyException()
        val gate = FramePrivacyGate(finder, canary, clock = { now })
        val pixels = IntArray(4) { 0xFF778899.toInt() }
        val first = gate.release(pixels, 2, 2, nowMs = now) as FrameRelease.Withheld
        assertEquals(WithholdReason.DETECTOR_NOT_READY, first.reason)
        assertEquals(0, finder.frameCalls)

        finder.canaryFailure = null
        finder.canaryFaces = listOf(canary.expectedFace)
        now += 10L
        assertTrue(gate.release(pixels, 2, 2, nowMs = now) is FrameRelease.Released)
    }

    @Test
    fun canaryBoxThatMissesTheDrawnHeadFailsClosed() {
        val finder = ScriptedFaceFinder(canary)
        finder.canaryFaces = listOf(PixelBox(0, 0, 2, 2))
        val gate = FramePrivacyGate(finder, canary, clock = { 0L })
        val decision = gate.release(IntArray(4) { 1 }, 2, 2, nowMs = 0L) as FrameRelease.Withheld
        assertEquals(WithholdReason.CANARY_FAILED, decision.reason)
    }

    @Test
    fun missRightAfterADetectionStaysBlurred() {
        val finder = ScriptedFaceFinder(canary)
        val gate = gate(finder, passingCanary = true)
        val face = PixelBox(32, 32, 48, 48)
        finder.frameFaces = listOf(face)
        val raw = faceImage()
        val first = gate.release(raw.copyOf(), 80, 80, source = FrameSource.GLASSES_PREVIEW) as FrameRelease.Released
        assertTrue(first.frame.pixels[32 * 80 + 30] != raw[32 * 80 + 30])

        finder.frameFaces = emptyList()
        val missed = gate.release(raw.copyOf(), 80, 80, source = FrameSource.GLASSES_PREVIEW) as FrameRelease.Released
        assertTrue(missed.frame.pixels[32 * 80 + 30] != raw[32 * 80 + 30])
    }

    @Test
    fun heldBoxesExpireAfterFiveEmptyFrames() {
        val finder = ScriptedFaceFinder(canary)
        val gate = gate(finder, passingCanary = true)
        finder.frameFaces = listOf(PixelBox(32, 32, 48, 48))
        val raw = faceImage()
        gate.release(raw.copyOf(), 80, 80, source = FrameSource.GLASSES_PREVIEW)
        finder.frameFaces = emptyList()
        repeat(HELD_FACE_EMPTY_FRAMES) {
            val held = gate.release(raw.copyOf(), 80, 80, source = FrameSource.GLASSES_PREVIEW) as FrameRelease.Released
            assertTrue(held.frame.pixels[32 * 80 + 30] != raw[32 * 80 + 30])
        }
        val expired = gate.release(raw.copyOf(), 80, 80, source = FrameSource.GLASSES_PREVIEW) as FrameRelease.Released
        assertEquals(raw[32 * 80 + 30], expired.frame.pixels[32 * 80 + 30])
    }

    @Test
    fun sourceChangeAndStopClearHeldBoxes() {
        val finder = ScriptedFaceFinder(canary)
        val gate = gate(finder, passingCanary = true)
        finder.frameFaces = listOf(PixelBox(32, 32, 48, 48))
        val raw = faceImage()
        gate.release(raw.copyOf(), 80, 80, source = FrameSource.GLASSES_PREVIEW)
        finder.frameFaces = emptyList()
        val otherSource = gate.release(raw.copyOf(), 80, 80, source = FrameSource.LABEL_PHOTO) as FrameRelease.Released
        assertEquals(raw[32 * 80 + 30], otherSource.frame.pixels[32 * 80 + 30])

        finder.frameFaces = listOf(PixelBox(32, 32, 48, 48))
        gate.release(raw.copyOf(), 80, 80, source = FrameSource.GLASSES_PREVIEW)
        gate.clearHeldFaces()
        finder.frameFaces = emptyList()
        val afterStop = gate.release(raw.copyOf(), 80, 80, source = FrameSource.GLASSES_PREVIEW) as FrameRelease.Released
        assertEquals(raw[32 * 80 + 30], afterStop.frame.pixels[32 * 80 + 30])
    }

    @Test
    fun degenerateDetectorBoxFailsClosed() {
        val finder = ScriptedFaceFinder(canary)
        finder.frameFaces = listOf(PixelBox(1, 1, 1, 4))
        val gate = gate(finder, passingCanary = true)
        val decision = gate.release(IntArray(16) { 0xFF222222.toInt() }, 4, 4, nowMs = 0L) as FrameRelease.Withheld
        assertEquals(WithholdReason.DETECTION_FAILED, decision.reason)
        assertTrue(decision.blackPixels != null)
    }

    private fun assertWithheld(
        pixels: IntArray,
        failure: Throwable,
        reason: WithholdReason,
        black: Boolean,
    ) {
        val original = pixels.copyOf()
        val finder = ScriptedFaceFinder(canary)
        finder.frameFailure = failure
        val gate = gate(finder, passingCanary = true)
        val decision = gate.release(pixels, 4, 4, nowMs = 0L) as FrameRelease.Withheld
        assertEquals(reason, decision.reason)
        if (black) {
            assertTrue(requireNotNull(decision.blackPixels).all { it == OPAQUE_BLACK })
            assertNotSame(pixels, decision.blackPixels)
        } else {
            assertTrue(decision.blackPixels == null)
        }
        assertArrayEquals(original, pixels)
    }

    private fun faceImage(): IntArray {
        val pixels = IntArray(80 * 80) { OPAQUE_BLACK or 0x111111 }
        pixels[32 * 80 + 30] = 0xFFEEEEEE.toInt()
        return pixels
    }

    private fun gate(finder: ScriptedFaceFinder, passingCanary: Boolean): FramePrivacyGate {
        if (passingCanary) finder.canaryFaces = listOf(canary.expectedFace)
        return FramePrivacyGate(finder, canary, clock = { 0L })
    }
}

private class ScriptedFaceFinder(private val canary: CanaryFrame) : FaceBoxFinder {
    var frameFaces: List<PixelBox> = emptyList()
    var canaryFaces: List<PixelBox>? = null
    var frameFailure: Throwable? = null
    var canaryFailure: Throwable? = null
    var frameCalls = 0
    var canaryCalls = 0

    override fun findFaces(
        pixels: IntArray,
        width: Int,
        height: Int,
        rotationDegrees: Int,
        timeoutMs: Long,
    ): List<PixelBox> {
        if (pixels === canary.pixels) {
            canaryCalls++
            canaryFailure?.let { throw it }
            return canaryFaces ?: emptyList()
        }
        frameCalls++
        frameFailure?.let { throw it }
        return frameFaces
    }
}
