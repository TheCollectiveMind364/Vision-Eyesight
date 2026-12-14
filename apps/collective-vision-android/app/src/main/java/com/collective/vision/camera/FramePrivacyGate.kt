package com.collective.vision.camera

internal enum class WithholdReason {
    INVALID_FRAME,
    DETECTOR_NOT_READY,
    CANARY_FAILED,
    DETECTION_FAILED,
    TIMED_OUT,
    CANCELLED,
}

internal class FaceGateNotReadyException : Exception()
internal class FaceGateTimeoutException : Exception()
internal class FaceGateCancelledException : Exception()
internal class FaceGateDetectException : Exception()

/**
 * Finds face boxes in an ARGB frame. An empty list means no face.
 * Implementations must not keep the pixel array, a crop, or the boxes after return.
 */
internal fun interface FaceBoxFinder {
    fun findFaces(
        pixels: IntArray,
        width: Int,
        height: Int,
        rotationDegrees: Int,
        timeoutMs: Long,
    ): List<PixelBox>
}

internal sealed class FrameRelease {
    class Released(val frame: FramePrivacyGate.ReleasedFrame) : FrameRelease()
    class Withheld(
        val reason: WithholdReason,
        val width: Int,
        val height: Int,
        /** Full-frame black replacement. Null means the caller should drop the frame. */
        val blackPixels: IntArray?,
    ) : FrameRelease()
}

/**
 * One blur stage for every Android pixel buffer this app displays or sends on
 * to text recognition. An empty face list is a successful "no faces" result
 * after any held boxes expire. The last boxes stay in memory for
 * [HELD_FACE_EMPTY_FRAMES] empty results, then are dropped. They clear on a
 * source change, [clearHeldFaces], or a failed canary. They are not logged.
 * Detection failure, timeout, cancellation, an invalid buffer, or a failed
 * canary withholds the frame. A late detector result is not applied.
 *
 * The canary runs at first use and again every five minutes while it is passing.
 * While it is failing, the next call tries again and frames stay withheld.
 * Nothing here is written to disk, logged, or uploaded.
 */
internal class FramePrivacyGate(
    private val finder: FaceBoxFinder,
    private val canary: CanaryFrame,
    private val converter: I420FrameConverter = I420FrameConverter(),
    private val clock: () -> Long = { android.os.SystemClock.elapsedRealtime() },
    private val frameTimeoutMs: Long = FRAME_TIMEOUT_MS,
    private val canaryTimeoutMs: Long = CANARY_TIMEOUT_MS,
    private val canaryIntervalMs: Long = CANARY_INTERVAL_MS,
) {
    /**
     * Pixels the gate has released. The constructor is internal, and
     * ReleasedFrameAccessTest fails the build if any other main source file
     * calls it. Callers outside this class receive a frame only from [release].
     */
    class ReleasedFrame internal constructor(
        val pixels: IntArray,
        val width: Int,
        val height: Int,
    )

    private val lock = Any()
    private var canaryPassing = false
    private var lastCanaryAtMs = Long.MIN_VALUE
    private var lastCanaryNotReady = false
    private var heldBoxes: List<PixelBox> = emptyList()
    private var emptyStreak: Int = 0
    private var heldSource: FrameSource? = null

    fun clearHeldFaces() {
        synchronized(lock) {
            heldBoxes = emptyList()
            emptyStreak = 0
            heldSource = null
        }
    }

    fun warm(nowMs: Long = clock()): Boolean {
        synchronized(lock) {
            runCanary(nowMs)
            return canaryPassing
        }
    }

    fun release(
        pixels: IntArray,
        width: Int,
        height: Int,
        source: FrameSource = FrameSource.GLASSES_PREVIEW,
        rotationDegrees: Int = 0,
        nowMs: Long = clock(),
    ): FrameRelease {
        synchronized(lock) {
            if (heldSource != source) {
                heldBoxes = emptyList()
                emptyStreak = 0
                heldSource = source
            }
            if (!bufferMatches(pixels, width, height)) {
                return withhold(WithholdReason.INVALID_FRAME, width, height, black = true)
            }
            runCanary(nowMs)
            if (!canaryPassing) {
                heldBoxes = emptyList()
                emptyStreak = 0
                val reason = if (lastCanaryNotReady) {
                    WithholdReason.DETECTOR_NOT_READY
                } else {
                    WithholdReason.CANARY_FAILED
                }
                return withhold(reason, width, height, black = true)
            }
            val boxes = try {
                finder.findFaces(pixels, width, height, rotationDegrees, frameTimeoutMs)
            } catch (error: FaceGateNotReadyException) {
                return withhold(WithholdReason.DETECTOR_NOT_READY, width, height, black = true)
            } catch (error: FaceGateTimeoutException) {
                // The finder does not return a late box. This frame is withheld.
                return withhold(WithholdReason.TIMED_OUT, width, height, black = false)
            } catch (error: FaceGateCancelledException) {
                return withhold(WithholdReason.CANCELLED, width, height, black = false)
            } catch (error: java.util.concurrent.CancellationException) {
                return withhold(WithholdReason.CANCELLED, width, height, black = false)
            } catch (error: Exception) {
                return withhold(WithholdReason.DETECTION_FAILED, width, height, black = false)
            }
            if (boxes.any { it.width <= 0 || it.height <= 0 }) {
                return withhold(WithholdReason.DETECTION_FAILED, width, height, black = true)
            }
            val boxesToBlur = if (boxes.isNotEmpty()) {
                heldBoxes = boxes.map { it.copy() }
                emptyStreak = 0
                heldBoxes
            } else if (heldBoxes.isNotEmpty() && emptyStreak < HELD_FACE_EMPTY_FRAMES) {
                emptyStreak += 1
                heldBoxes
            } else {
                heldBoxes = emptyList()
                emptyStreak = 0
                emptyList()
            }
            val blurred = try {
                val regions = boxesToBlur.map { box ->
                    BlurRegion(bounds = padFaceBox(box), faceWidthPx = box.width)
                }
                converter.blurRegions(pixels, width, height, regions)
            } catch (error: Exception) {
                return withhold(WithholdReason.DETECTION_FAILED, width, height, black = true)
            }
            return FrameRelease.Released(ReleasedFrame(blurred, width, height))
        }
    }

    private fun runCanary(nowMs: Long) {
        val intervalElapsed = lastCanaryAtMs == Long.MIN_VALUE || nowMs - lastCanaryAtMs >= canaryIntervalMs
        if (canaryPassing && !intervalElapsed) return
        lastCanaryAtMs = nowMs
        try {
            val boxes = finder.findFaces(canary.pixels, canary.width, canary.height, 0, canaryTimeoutMs)
            lastCanaryNotReady = false
            canaryPassing = boxes.isNotEmpty() && boxes.any { overlapsCanary(it) }
        } catch (error: FaceGateNotReadyException) {
            lastCanaryNotReady = true
            canaryPassing = false
        } catch (error: Exception) {
            lastCanaryNotReady = false
            canaryPassing = false
        }
    }

    private fun overlapsCanary(box: PixelBox): Boolean {
        val head = canary.expectedFace
        val centerX = box.left + box.width / 2
        val centerY = box.top + box.height / 2
        val centerInside = centerX >= head.left && centerX < head.right &&
            centerY >= head.top && centerY < head.bottom
        return centerInside || intersectionOverUnion(box, head) > 0.0
    }

    private fun withhold(reason: WithholdReason, width: Int, height: Int, black: Boolean): FrameRelease.Withheld {
        return FrameRelease.Withheld(
            reason = reason,
            width = width,
            height = height,
            blackPixels = if (black) blackArgbOrNull(width, height) else null,
        )
    }

    private fun blackArgbOrNull(width: Int, height: Int): IntArray? {
        if (width <= 0 || height <= 0) return null
        val count = width.toLong() * height.toLong()
        if (count <= 0L || count > Int.MAX_VALUE) return null
        return IntArray(count.toInt()) { OPAQUE_BLACK }
    }

    private fun bufferMatches(pixels: IntArray, width: Int, height: Int): Boolean {
        if (width <= 0 || height <= 0) return false
        val expected = width.toLong() * height.toLong()
        return expected <= Int.MAX_VALUE && pixels.size.toLong() == expected
    }
}

internal typealias ReleasedFrame = FramePrivacyGate.ReleasedFrame
