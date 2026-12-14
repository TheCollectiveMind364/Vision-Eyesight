package com.collective.vision.camera

import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Runs the recall harness on the bundled ML Kit detector.
 * This records a number for these synthetic drawings on whatever device or
 * emulator executed the test. It does not assert the 99% / 95% release floor,
 * and it is not a moto g 2025 (XT2513V) measurement.
 *
 * The test skips, rather than failing the build, when the bundled native
 * library cannot be loaded. A skip means recall was not measured.
 */
@RunWith(AndroidJUnit4::class)
class FaceRecallHarnessAndroidTest {
    @Test
    fun reportsRecallOnSyntheticFixtures() {
        val finder = try {
            MlKitBundledFaceFinder()
        } catch (error: UnsatisfiedLinkError) {
            throw org.junit.AssumptionViolatedException(
                "Bundled ML Kit face detection did not load. Recall was not measured. ${error.message}",
            )
        }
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
        val message = "Synthetic-drawing recall only, not real faces and not moto g 2025 XT2513V. " +
            "standard=${report.standardHits}/${report.standardFaces} (${report.standardRecall}), " +
            "hard=${report.hardHits}/${report.hardFaces} (${report.hardRecall}), " +
            "detectorErrors=${report.detectorErrors}, " +
            "arithmeticFloor=${report.meetsReleaseFloorArithmetic}. " +
            "Release floor 99%/95% is not asserted."
        assertTrue(message, report.standardFaces > 0 && report.hardFaces > 0)
    }
}
