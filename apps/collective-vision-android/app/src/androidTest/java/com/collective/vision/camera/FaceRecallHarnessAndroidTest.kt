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
        val fixtures = SyntheticFaceFixtures.all()
        var standardFaces = 0
        var standardHits = 0
        var hardFaces = 0
        var hardHits = 0
        var timeouts = 0
        var notReady = 0
        var otherErrors = 0
        var firstError = ""
        for (fixture in fixtures) {
            val detected = detect(finder, fixture.pixels, fixture.width, fixture.height) { kind, detail ->
                when (kind) {
                    "timeout" -> timeouts++
                    "not-ready" -> notReady++
                    else -> otherErrors++
                }
                if (firstError.isEmpty()) firstError = "$kind $detail"
            }
            val hits = if (detected == null) {
                0
            } else {
                fixture.faces.count { truth ->
                    detected.any { intersectionOverUnion(it, truth) >= RECALL_IOU }
                }
            }
            if (hits > 0) {
                log("FaceRecall", "FIXTURE_HIT name=${fixture.name} hits=$hits/${fixture.faces.size}")
            }
            when (fixture.difficulty) {
                FaceFixtureDifficulty.STANDARD -> {
                    standardFaces += fixture.faces.size
                    standardHits += hits
                }
                FaceFixtureDifficulty.HARD -> {
                    hardFaces += fixture.faces.size
                    hardHits += hits
                }
            }
        }
        val standardRecall = standardHits.toDouble() / standardFaces.toDouble()
        val hardRecall = hardHits.toDouble() / hardFaces.toDouble()
        val message = "RECALL_REPORT synthetic drawings only, not real faces, not moto g 2025 XT2513V. " +
            "standard=$standardHits/$standardFaces ($standardRecall), " +
            "hard=$hardHits/$hardFaces ($hardRecall), " +
            "timeouts=$timeouts notReady=$notReady otherErrors=$otherErrors firstError=$firstError. " +
            "Release floor 99%/95% is not claimed for real faces."
        log("FaceRecall", message)
        assertTrue(message, standardFaces > 0 && hardFaces > 0)
    }

    @Test
    fun reportsWhetherShippedCanaryDrawingIsDetected() {
        val finder = finderOrSkip()
        val canary = SyntheticFaceFixtures.canaryFrame()
        val boxes = detect(finder, canary.pixels, canary.width, canary.height) { kind, detail ->
            val message = "CANARY_RESULT detected=false error=$kind $detail"
            log("FaceCanary", message)
        } ?: emptyList()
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
        for (probe in extraCanaryProbes()) {
            val probeBoxes = detect(finder, probe.frame.pixels, probe.frame.width, probe.frame.height) { kind, detail ->
                log("FaceCanary", "CANARY_PROBE name=${probe.name} detected=false error=$kind $detail")
            } ?: emptyList()
            val probeHead = probe.frame.expectedFace
            val probeHit = probeBoxes.any { box ->
                intersectionOverUnion(box, probeHead) > 0.0 ||
                    (box.left + box.width / 2) in probeHead.left until probeHead.right
            }
            log(
                "FaceCanary",
                "CANARY_PROBE name=${probe.name} detected=$probeHit boxes=${probeBoxes.size}",
            )
        }
        assertTrue(message, canary.pixels.isNotEmpty())
    }

    private data class NamedCanary(val name: String, val frame: CanaryFrame)

    private fun extraCanaryProbes(): List<NamedCanary> {
        val specs = listOf(
            Triple("tight-crop", PixelBox(20, 10, 300, 390), 0xFFD7A37A.toInt()),
            Triple("light-skin-white-bg", PixelBox(70, 40, 250, 340), 0xFFF3C7A6.toInt()),
            Triple("dark-skin", PixelBox(60, 30, 260, 350), 0xFF6B3E2E.toInt()),
        )
        return specs.map { (name, head, skin) ->
            val background = if (name == "light-skin-white-bg") 0xFFF7F4EF.toInt() else 0xFF3E4C59.toInt()
            NamedCanary(
                name,
                CanaryFrame(
                    width = 320,
                    height = 400,
                    pixels = SyntheticFacePainter.paint(
                        width = 320,
                        height = 400,
                        background = background,
                        faces = listOf(DrawnFace(head = head, skin = skin)),
                        seed = name.hashCode(),
                    ),
                    expectedFace = head,
                    source = SyntheticFacePainter.SOURCE,
                    licence = SyntheticFacePainter.LICENCE,
                ),
            )
        }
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

    /**
     * One image at a time. A timeout leaves ML Kit busy, so the next call can
     * be not-ready until that task finishes. Those calls are retried instead of
     * being counted as misses.
     */
    private fun detect(
        finder: MlKitBundledFaceFinder,
        pixels: IntArray,
        width: Int,
        height: Int,
        onFinalFailure: (kind: String, detail: String) -> Unit,
    ): List<PixelBox>? {
        var notReadyTries = 0
        while (notReadyTries < 40) {
            try {
                return finder.findFaces(pixels, width, height, 0, 2_000L)
            } catch (error: FaceGateNotReadyException) {
                notReadyTries++
                Thread.sleep(50)
            } catch (error: FaceGateTimeoutException) {
                Thread.sleep(250)
                onFinalFailure("timeout", "budget exceeded")
                return null
            } catch (error: UnsatisfiedLinkError) {
                throw org.junit.AssumptionViolatedException("ML Kit native library did not load. ${error.message}")
            } catch (error: Throwable) {
                onFinalFailure(error.javaClass.simpleName, error.message ?: "")
                return null
            }
        }
        onFinalFailure("not-ready", "detector stayed busy")
        return null
    }

    private fun log(tag: String, message: String) {
        Log.i(tag, message)
        println("$tag $message")
        System.err.println("$tag $message")
    }
}
