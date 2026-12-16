package com.collective.vision.camera

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FaceRecallHarnessTest {
    @Test
    fun fixturesAreSyntheticAndLargeEnoughForTheFloor() {
        val standard = SyntheticFaceFixtures.standard()
        val hard = SyntheticFaceFixtures.hard()
        val standardFaces = standard.sumOf { it.faces.size }
        val hardFaces = hard.sumOf { it.faces.size }
        assertTrue(standardFaces >= 100)
        assertTrue(hardFaces >= 40)
        for (fixture in standard + hard) {
            assertTrue(fixture.source.contains("SyntheticFacePainter"))
            assertTrue(fixture.source.contains("Not a photograph"))
            assertTrue(fixture.licence.contains("No real person's likeness"))
            assertEquals(fixture.width * fixture.height, fixture.pixels.size)
            assertTrue(fixture.faces.isNotEmpty())
        }
        val canary = SyntheticFaceFixtures.canaryFrame()
        assertTrue(canary.source.contains("Not a photograph"))
        assertTrue(canary.expectedFace.width > 0)
    }

    @Test
    fun perfectDetectionsScoreFullRecallAndMissesLowerIt() {
        val fixtures = listOf(
            tiny("standard-a", FaceFixtureDifficulty.STANDARD, PixelBox(0, 0, 4, 4)),
            tiny("standard-b", FaceFixtureDifficulty.STANDARD, PixelBox(1, 1, 3, 3)),
            tiny("hard-a", FaceFixtureDifficulty.HARD, PixelBox(0, 0, 2, 2)),
        )
        val perfect = FaceRecallHarness.measure(
            fixtures,
            finder = { pixels, _, _, _, _ -> fixtures.first { it.pixels === pixels }.faces },
            measuredWithDetector = "scripted-perfect",
        )
        assertEquals(2, perfect.standardFaces)
        assertEquals(2, perfect.standardHits)
        assertEquals(1, perfect.hardFaces)
        assertEquals(1, perfect.hardHits)
        assertEquals(1.0, perfect.standardRecall, 0.0001)
        assertEquals(1.0, perfect.hardRecall, 0.0001)
        assertTrue(perfect.meetsReleaseFloorArithmetic)
        assertFalse(perfect.measuredWithDetector.contains("ML Kit"))

        val missesHard = FaceRecallHarness.measure(
            fixtures,
            finder = { pixels, _, _, _, _ ->
                val fixture = fixtures.first { it.pixels === pixels }
                if (fixture.difficulty == FaceFixtureDifficulty.HARD) emptyList() else fixture.faces
            },
            measuredWithDetector = "scripted-miss",
        )
        assertEquals(1.0, missesHard.standardRecall, 0.0001)
        assertEquals(0.0, missesHard.hardRecall, 0.0001)
        assertFalse(missesHard.meetsReleaseFloorArithmetic)
    }

    @Test
    fun detectorErrorsCountAsMisses() {
        val fixtures = listOf(tiny("standard-a", FaceFixtureDifficulty.STANDARD, PixelBox(0, 0, 4, 4)))
        val report = FaceRecallHarness.measure(
            fixtures,
            finder = { _, _, _, _, _ -> throw FaceGateTimeoutException() },
            measuredWithDetector = "scripted-timeout",
        )
        assertEquals(1, report.detectorErrors)
        assertEquals(0, report.standardHits)
        assertEquals(0.0, report.standardRecall, 0.0001)
    }

    @Test
    fun iouThresholdRequiresOverlapRatherThanASharedEdge() {
        val truth = PixelBox(0, 0, 10, 10)
        val identical = PixelBox(0, 0, 10, 10)
        val disjoint = PixelBox(10, 0, 20, 10)
        assertEquals(1.0, intersectionOverUnion(truth, identical), 0.0001)
        assertEquals(0.0, intersectionOverUnion(truth, disjoint), 0.0001)
    }

    @Test
    fun copyDoesNotClaimUnmeasuredTargets() {
        val lines = listOf(
            FaceBlurCopy.GLASSES_PREVIEW_CAPTION,
            FaceBlurCopy.GLASSES_FLOWING,
            FaceBlurCopy.LABEL_PHOTO_CAPTION,
            FaceBlurCopy.LABEL_PHOTO_WITHHELD,
            FaceBlurCopy.BARCODE_SCANNER_CAPTION,
        ) + WithholdReason.entries.map(FaceBlurCopy::withheldStatus)
        for (line in lines) {
            val lower = line.lowercase()
            assertFalse(lower.contains("99%"))
            assertFalse(lower.contains("95%"))
            assertFalse(lower.contains("moto g"))
            assertFalse(lower.contains("phone camera is blurred"))
            assertFalse(lower.contains("every camera"))
            assertFalse(lower.contains("were blurred"))
            assertFalse(lower.contains("faces are blurred"))
        }
        assertTrue(FaceBlurCopy.GLASSES_PREVIEW_CAPTION.contains("detection can miss faces"))
        assertTrue(FaceBlurCopy.GLASSES_PREVIEW_CAPTION.contains("Recall is not yet measured"))
        assertTrue(FaceBlurCopy.GLASSES_FLOWING.contains("detection can miss faces"))
        assertTrue(FaceBlurCopy.GLASSES_PREVIEW_CAPTION.contains(FaceBlurCopy.AIM_AT_PRODUCTS))
        assertTrue(FaceBlurCopy.LABEL_PHOTO_CAPTION.contains(FaceBlurCopy.AIM_AT_PRODUCTS))
        assertTrue(FaceBlurCopy.BARCODE_SCANNER_CAPTION.contains("not a camera frame"))
        assertEquals(100L, FRAME_TIMEOUT_MS)
    }

    @Test
    fun pathListMatchesWhatThisAppActuallyHas() {
        val paths = androidFramePaths().associateBy { it.id }
        assertEquals(FramePathStatus.GATED, paths.getValue("glasses-decoded-preview").status)
        assertEquals(FramePathStatus.GATED, paths.getValue("label-photo").status)
        assertEquals(FramePathStatus.NOT_IN_APP, paths.getValue("phone-camera").status)
        assertEquals(FramePathStatus.NO_PIXELS_IN_APP, paths.getValue("play-services-barcode-scanner").status)
        assertEquals(FramePathStatus.NOT_IN_APP, paths.getValue("object-detector").status)
        assertEquals(FramePathStatus.NOT_IN_APP, paths.getValue("feature-print").status)
    }

    private fun tiny(name: String, difficulty: FaceFixtureDifficulty, face: PixelBox): FaceFixture {
        return FaceFixture(
            name = name,
            difficulty = difficulty,
            width = 4,
            height = 4,
            pixels = IntArray(16) { name.hashCode() + it },
            faces = listOf(face),
            source = SyntheticFacePainter.SOURCE,
            licence = SyntheticFacePainter.LICENCE,
        )
    }
}
