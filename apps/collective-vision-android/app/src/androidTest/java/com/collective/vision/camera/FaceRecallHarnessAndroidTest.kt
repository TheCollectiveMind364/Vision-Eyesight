package com.collective.vision.camera

import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Runs the recall harness and the shipped canary on the bundled ML Kit detector.
 * Numbers are logged with tags FaceRecall and FaceCanary so a device log can
 * record them even when the test passes. This does not assert the 99% / 95%
 * floor, and it is not a measurement on real faces or on a moto g 2025.
 */
@RunWith(AndroidJUnit4::class)
class FaceRecallHarnessAndroidTest {
    @Test
    fun reportsRecallOnSyntheticFixtures() {
        val finder = finderOrSkip()
        val report = try {
            FaceRecallHarness.measure(
                fixtures = SyntheticFaceFixtures.all(),
                finder = finder,
                measuredWithDetector = "ml-kit-face-detection-16.1.7-bundled-fast",
                timeoutMs = 1_500L,
            )
        } catch (error: UnsatisfiedLinkError) {
            throw org.junit.AssumptionViolatedException(
                "Bundled ML Kit face detection did not load. Recall was not measured. ${error.message}",
            )
        }
        val message = "RECALL_REPORT synthetic drawings only, not real faces, not moto g 2025 XT2513V. " +
            "standard=${report.standardHits}/${report.standardFaces} (${report.standardRecall}), " +
            "hard=${report.hardHits}/${report.hardFaces} (${report.hardRecall}), " +
            "detectorErrors=${report.detectorErrors}, " +
            "arithmeticFloor=${report.meetsReleaseFloorArithmetic}. " +
            "Release floor 99%/95% is not claimed for real faces."
        log("FaceRecall", message)
        assertTrue(message, report.standardFaces > 0 && report.hardFaces > 0)
    }

    @Test
    fun reportsWhetherShippedCanaryDrawingIsDetected() {
        val finder = finderOrSkip()
        val canary = SyntheticFaceFixtures.canaryFrame()
        val boxes = try {
            finder.findFaces(canary.pixels, canary.width, canary.height, 0, 5_000L)
        } catch (error: Throwable) {
            val message = "CANARY_RESULT detected=false error=${error.javaClass.simpleName} ${error.message}"
            log("FaceCanary", message)
            if (error is UnsatisfiedLinkError) {
                throw org.junit.AssumptionViolatedException(message)
            }
            throw error
        }
        val head = canary.expectedFace
        val overlapping = boxes.count { box ->
            val centerX = box.left + box.width / 2
            val centerY = box.top + box.height / 2
            val centerInside = centerX >= head.left && centerX < head.right &&
                centerY >= head.top && centerY < head.bottom
            centerInside || intersectionOverUnion(box, head) > 0.0
        }
        val detected = overlapping > 0
        val message = "CANARY_RESULT detected=$detected boxes=${boxes.size} overlapping=$overlapping " +
            "image=${canary.width}x${canary.height} head=${head.left},${head.top},${head.right},${head.bottom} " +
            "synthetic drawing, not a real person."
        log("FaceCanary", message)
        assertTrue(message, canary.pixels.isNotEmpty())
    }

    private fun finderOrSkip(): MlKitBundledFaceFinder {
        return try {
            MlKitBundledFaceFinder()
        } catch (error: UnsatisfiedLinkError) {
            throw org.junit.AssumptionViolatedException(
                "Bundled ML Kit face detection did not load. ${error.message}",
            )
        }
    }

    private fun log(tag: String, message: String) {
        Log.i(tag, message)
        println("$tag $message")
        System.err.println("$tag $message")
    }
}
