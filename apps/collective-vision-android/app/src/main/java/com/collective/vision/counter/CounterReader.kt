package com.collective.vision.counter

import android.graphics.Bitmap
import android.graphics.Matrix
import androidx.camera.core.ImageProxy
import com.google.android.gms.tasks.Task
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.label.ImageLabeling
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.util.concurrent.TimeUnit

internal class CounterFrame private constructor(val bitmap: Bitmap, val scene: Scene) {
    companion object {
        fun fromCamera(proxy: ImageProxy): CounterFrame {
            val rotation = proxy.imageInfo.rotationDegrees
            require(rotation in listOf(0, 90, 180, 270))
            val raw = proxy.toBitmap()
            val upright = if (rotation == 0) raw else {
                val rotated = Bitmap.createBitmap(raw, 0, 0, raw.width, raw.height,
                    Matrix().apply { postRotate(rotation.toFloat()) }, true)
                if (rotated !== raw) raw.recycle()
                rotated
            }
            return fromUpright(upright)
        }

        // Preview and readers share one in-memory bitmap. Sample only a small
        // brightness grid to reject results for a scene that has moved away.
        fun fromUpright(bitmap: Bitmap): CounterFrame {
            val sample = Bitmap.createScaledBitmap(bitmap, 12, 12, true)
            try {
                val grid = IntArray(144) { i ->
                    val color = sample.getPixel(i % 12, i / 12)
                    ((color shr 16 and 255) * 3 + (color shr 8 and 255) * 6 + (color and 255)) / 10
                }
                return CounterFrame(bitmap, Scene(grid, bitmap.height > bitmap.width))
            } finally { if (sample !== bitmap) sample.recycle() }
        }
    }
}

/** One analysis executor per open session. No task sees a raw ImageProxy. */
internal class CounterReader(
    // Bounds the worker, never the visibility of an observation. The live
    // activity and session each independently enforce the frame deadline.
    private val taskTimeoutMs: Long = LiveCounter.EXPIRY_MS
) : AutoCloseable {
    private val codes = lazy {
        BarcodeScanning.getClient(BarcodeScannerOptions.Builder().setBarcodeFormats(
            Barcode.FORMAT_EAN_8, Barcode.FORMAT_EAN_13, Barcode.FORMAT_ITF, Barcode.FORMAT_UPC_A).build())
    }
    private val text = lazy { TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS) }
    private val labels = lazy { ImageLabeling.getClient(ImageLabelerOptions.DEFAULT_OPTIONS) }

    // The ML Kit task may outlive a timeout. Never queue up another full frame behind it.
    private var outstanding: Task<*>? = null
    private fun <T> await(task: () -> Task<T>): T? = try {
        val work = task()
        outstanding = work
        Tasks.await(work, taskTimeoutMs, TimeUnit.MILLISECONDS)
    } catch (_: java.util.concurrent.ExecutionException) { null }
      catch (_: RuntimeException) { null }
      finally { if (outstanding?.isComplete == true) outstanding = null }

    fun read(frame: CounterFrame, question: Question, valid: () -> Boolean): Observation? {
        if (!valid() || outstanding?.isComplete == false) return null
        // Keep the preview full size. Bound work on the same upright pixels used
        // for both barcode and lettering, retaining the entire field of view.
        val source = frame.bitmap
        val longest = maxOf(source.width, source.height)
        // Barcode-only reads on glasses need the narrow bars. Keep the normal OCR budget.
        val limit = if (question == Question.CODE) 1280 else 640
        val scaled = if (longest <= limit) source else Bitmap.createScaledBitmap(source,
            maxOf(1, source.width * limit / longest), maxOf(1, source.height * limit / longest), true)
        if (!valid()) return null
        val image = InputImage.fromBitmap(scaled, 0)
        val barcodes = await { codes.value.process(image) }?.mapNotNull { barcode ->
            val raw = barcode.rawValue ?: return@mapNotNull null
            when (barcode.format) {
                Barcode.FORMAT_UPC_A -> if (raw.length == 12) "0$raw" else null
                Barcode.FORMAT_ITF -> raw.takeIf { it.length == 14 }
                else -> raw
            }
        }
        if (!valid()) return null
        val hasCode = !Observation.needsObjectHint(barcodes)
        if (question == Question.CODE || (question == Question.DESCRIBE && hasCode)) {
            return Observation(null, barcodes, emptyList())
        }
        val lines = await { text.value.process(image) }?.textBlocks?.flatMap { it.lines }
            ?.sortedByDescending { it.boundingBox?.height() ?: 0 }?.map { Candidate(it.text, it.confidence, it.boundingBox?.top ?: Int.MAX_VALUE) }
        if (!valid()) return null
        // A code or conflict already determines the description. Avoid another model in this case.
        val categories = if (hasCode || question != Question.DESCRIBE) emptyList() else
            await { labels.value.process(image) }.orEmpty().take(8).map { Candidate(it.text, it.confidence) }
        return if (valid()) Observation(lines, barcodes, categories) else null
    }

    override fun close() {
        if (codes.isInitialized()) codes.value.close()
        if (text.isInitialized()) text.value.close()
        if (labels.isInitialized()) labels.value.close()
    }
}
