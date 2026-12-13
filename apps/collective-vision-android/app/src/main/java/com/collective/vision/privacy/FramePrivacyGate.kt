package com.collective.vision.privacy

import android.graphics.Bitmap
import android.graphics.Rect
import com.collective.vision.camera.I420FrameConverter
import com.collective.vision.camera.PixelRect
import java.util.concurrent.atomic.AtomicBoolean

enum class FrameSource { META_GLASSES, PHONE_CAMERA, STILL_PHOTO, MOCK }

data class RawFrame(
    val width: Int,
    val height: Int,
    val argb: IntArray,
    val source: FrameSource,
)

/**
 * Detection boxes only. A future MediaPipe BlazeFace full-range adapter can
 * replace the production detector after a device measurement. Implementations
 * must not retain crops, landmarks, embeddings, or tracking ids.
 */
fun interface OnDeviceFaceDetector {
    fun detect(frame: RawFrame): List<Rect>
}

class ReleasedFrame private constructor(
    val width: Int,
    val height: Int,
    val argb: IntArray,
) {
    fun toBitmap(): Bitmap = Bitmap.createBitmap(argb, width, height, Bitmap.Config.ARGB_8888)

    companion object {
        internal fun fromGate(width: Int, height: Int, argb: IntArray) = ReleasedFrame(width, height, argb)
    }
}

sealed class FrameRelease {
    class Shown(val frame: ReleasedFrame) : FrameRelease()
    data object Withheld : FrameRelease()
}

const val PREVIEW_WITHHELD_TEXT = "Preview withheld until on-device face blur succeeds."
const val FACE_BLUR_BUDGET_MS = 50L

/**
 * The privacy gate owns this switch. Default builds leave it false, so the
 * Play services live barcode camera cannot run. Turning it on is a source change.
 */
object LiveScannerPolicy {
    const val allowUngatedSystemScanner = false
}

enum class BarcodeCaptureRoute { GATED_STILL_PHOTO, UNGATED_SYSTEM_SCANNER }

fun barcodeCaptureRoute(
    allowUngatedSystemScanner: Boolean = LiveScannerPolicy.allowUngatedSystemScanner,
): BarcodeCaptureRoute =
    if (allowUngatedSystemScanner) BarcodeCaptureRoute.UNGATED_SYSTEM_SCANNER
    else BarcodeCaptureRoute.GATED_STILL_PHOTO

/**
 * The only type that may publish camera or still-photo pixels.
 * [accept] copies the input, blurs expanded face boxes with [I420FrameConverter],
 * and returns a [ReleasedFrame] that does not alias the caller's buffer.
 * A missing or throwing detector withholds the frame. No face data is stored.
 */
class FramePrivacyGate(
    private val detector: OnDeviceFaceDetector?,
) {
    fun accept(raw: RawFrame): FrameRelease {
        val detector = this.detector ?: return FrameRelease.Withheld
        val boxes = try {
            detector.detect(raw).map { PixelRect(it.left, it.top, it.right, it.bottom) }
        } catch (error: Exception) {
            return FrameRelease.Withheld
        }
        return obscure(raw, boxes)
    }

    /** Chart tests pass integer boxes so JVM android.graphics.Rect stubs are not required. */
    internal fun acceptForTest(raw: RawFrame, boxes: List<PixelRect>?): FrameRelease {
        if (boxes == null) return FrameRelease.Withheld
        return obscure(raw, boxes)
    }

    private fun obscure(raw: RawFrame, boxes: List<PixelRect>): FrameRelease {
        if (raw.width <= 0 || raw.height <= 0 || raw.argb.size != raw.width * raw.height) {
            return FrameRelease.Withheld
        }
        val output = raw.argb.copyOf()
        val blurrer = I420FrameConverter()
        for (box in boxes) {
            val expanded = expandFace(box, raw.width, raw.height) ?: continue
            val block = maxOf(16, expanded.right - expanded.left, expanded.bottom - expanded.top)
            blurrer.blurPixelRegions(output, raw.width, raw.height, listOf(expanded), block)
        }
        return FrameRelease.Shown(ReleasedFrame.fromGate(raw.width, raw.height, output))
    }

    private fun expandFace(box: PixelRect, width: Int, height: Int): PixelRect? {
        val boxWidth = box.right - box.left
        val boxHeight = box.bottom - box.top
        if (boxWidth <= 0 || boxHeight <= 0) return null
        val pad = maxOf(8, boxWidth / 4, boxHeight / 4)
        val left = (box.left - pad).coerceAtLeast(0)
        val top = (box.top - pad).coerceAtLeast(0)
        val right = (box.right + pad).coerceAtMost(width)
        val bottom = (box.bottom + pad).coerceAtMost(height)
        if (right <= left || bottom <= top) return null
        return PixelRect(left, top, right, bottom)
    }
}

class LiveFramePipeline(
    private val gate: FramePrivacyGate,
) {
    private val busy = AtomicBoolean(false)

    fun submit(
        raw: RawFrame,
        preview: (ReleasedFrame?) -> Unit,
        detectObjects: (ReleasedFrame) -> Unit,
        readText: (ReleasedFrame) -> Unit,
        readBarcode: (ReleasedFrame) -> Unit,
    ) {
        if (!busy.compareAndSet(false, true)) {
            preview(null)
            return
        }
        try {
            val started = System.nanoTime()
            val release = gate.accept(raw)
            val elapsedMs = (System.nanoTime() - started) / 1_000_000
            if (elapsedMs > FACE_BLUR_BUDGET_MS) {
                preview(null)
                return
            }
            when (release) {
                is FrameRelease.Shown -> {
                    preview(release.frame)
                    detectObjects(release.frame)
                    readText(release.frame)
                    readBarcode(release.frame)
                }
                FrameRelease.Withheld -> preview(null)
            }
        } finally {
            busy.set(false)
        }
    }
}
