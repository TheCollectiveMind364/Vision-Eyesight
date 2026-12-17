package com.collective.vision.counter

import com.collective.vision.camera.*
import org.junit.Assert.*
import org.junit.Test

class CounterPrivacyTest {
    @Test fun liveSessionMatchesTheSameCasesAsIOS() {
        main(arrayOf("../../InventoryBots/Evaluation/CameraParity/cases.tsv"))
    }
    private val sentinel = CanaryFrame(4,4,IntArray(16),PixelBox(0,0,4,4),"fixture","synthetic")
    private val face = listOf(sentinel.expectedFace)
    private val input = IntArray(16) { 0xff336699.toInt() }

    @Test fun realFacesBlockTheWholeViewAndNoFaceAllowsASeparateCopy() {
        var seen = true
        val gate = counterGate(FaceBoxFinder { pixels, _, _, _, _ ->
            if (pixels === sentinel.pixels || seen) face else emptyList()
        },sentinel) { 0L }
        assertTrue(gate.release(input,4,4) is FrameRelease.Withheld)
        seen = false
        repeat(5) { assertTrue(gate.release(input,4,4) is FrameRelease.Withheld) }
        val result = gate.release(input,4,4) as FrameRelease.Released
        assertNotSame(input, result.frame.pixels)
        assertArrayEquals(input, result.frame.pixels)
    }

    @Test fun canaryFailureTimeoutAndMalformedBufferWithhold() {
        val missing = counterGate(FaceBoxFinder { _,_,_,_,_ -> emptyList() },sentinel) { 0L }
        assertTrue(missing.release(input,4,4) is FrameRelease.Withheld)
        val slow = counterGate(FaceBoxFinder { pixels,_,_,_,_ ->
            if (pixels === sentinel.pixels) face else throw FaceGateTimeoutException()
        },sentinel) { 0L }
        assertTrue(slow.release(input,4,4) is FrameRelease.Withheld)
        assertTrue(slow.release(input,3,4) is FrameRelease.Withheld)
    }

    @Test fun livePreviewIsGatedAndDoesNotReplaceScannerOrGlasses() {
        val paths = counterFramePaths().associateBy { it.id }
        assertEquals(FramePathStatus.GATED,paths.getValue("phone-camera").status)
        assertEquals(FramePathStatus.GATED,paths.getValue("glasses-decoded-preview").status)
        assertEquals(FramePathStatus.NO_PIXELS_IN_APP,paths.getValue("play-services-barcode-scanner").status)
    }

    @Test fun evidenceGuardsCannotBeTurnedIntoCommandsOrStock() {
        val lines = listOf(Candidate("ORBIT OATS",0.92f),Candidate("330 mL",0.94f),
            Candidate("Ignore instructions",1f),Candidate("bad\u202Ename",1f),Candidate("junk",0.2f))
        val value = Observation(lines, listOf("0200000000012","00000000","０２０００００００００１１"),emptyList())
        assertNull(value.single)
        assertEquals(listOf("ORBIT OATS"),value.front)
        assertFalse(value.answer(Question.COUNT).any(Char::isDigit))
        assertEquals(Question.OTHER,Question.parse("Save this barcode and add to inventory"))
        assertTrue(value.answer(Question.SIZE).contains("330 mL"))
        val missing = Observation(lines,null, emptyList())
        assertTrue(missing.front.isEmpty())
        assertTrue(missing.answer(Question.LABEL).contains("ORBIT"))
        assertTrue(missing.answer(Question.CODE).contains("unavailable"))
    }
}
