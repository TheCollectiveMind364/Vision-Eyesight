package com.collective.vision.counter

import android.graphics.Bitmap
import android.graphics.Matrix
import androidx.camera.core.ImageProxy
import com.collective.vision.camera.*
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

/** A separate gate instance keeps held face state isolated from glasses and still photos.
 * The synthetic canary must detect its face. Every real face withholds the entire view.
 */
internal fun counterGate(finder: FaceBoxFinder, canary: CanaryFrame, now: () -> Long): FramePrivacyGate {
    val strict = FaceBoxFinder { pixels, width, height, rotation, budget ->
        val boxes = finder.findFaces(pixels, width, height, rotation, budget)
        if (pixels !== canary.pixels && boxes.isNotEmpty()) throw FaceGateDetectException()
        boxes
    }
    return FramePrivacyGate(finder = strict, canary = canary, clock = now)
}

internal class CounterFrame private constructor(val bitmap: Bitmap, val scene: Scene) {
    companion object {
        // One isolated source. Input and synthetic face verification run off the UI thread.
        private val gate by lazy {
            counterGate(MlKitBundledFaceFinder(), SyntheticFaceFixtures.canaryFrame(), android.os.SystemClock::elapsedRealtime)
        }

        fun checked(proxy: ImageProxy): CounterFrame? {
            val rotation = proxy.imageInfo.rotationDegrees
            require(rotation in listOf(0,90,180,270))
            val raw = proxy.toBitmap()
            try {
                val upright = if (rotation == 0) raw else Bitmap.createBitmap(raw, 0, 0, raw.width, raw.height,
                    Matrix().apply { postRotate(rotation.toFloat()) }, true)
                try {
                    val w = upright.width
                    val h = upright.height
                    val pixels = IntArray(w * h)
                    val result = try {
                        upright.getPixels(pixels, 0, w, 0, 0, w, h)
                        gate.release(pixels, w, h, rotationDegrees = 0)
                    } finally { pixels.fill(0) }
                    return (result as? FrameRelease.Released)?.frame?.let { released(it) }
                } finally { if (upright !== raw) upright.recycle() }
            } finally { raw.recycle() }
        }

        private fun released(frame: ReleasedFrame): CounterFrame {
            val pixels = PreviewFrame.argb(frame)
            val w = frame.width
            val h = frame.height
            try {
                val grid = IntArray(144) { index ->
                    var light = 0
                    for (y in 0..3) for (x in 0..3) {
                        val row = ((index / 12 * 4 + y) * h / 48)
                        val col = ((index % 12 * 4 + x) * w / 48)
                        val color = pixels[row*w + col]
                        light += (color shr 16 and 255) * 3 + (color shr 8 and 255) * 6 + (color and 255)
                    }
                    light / 160
                }
                return CounterFrame(Bitmap.createBitmap(pixels, w, h, Bitmap.Config.ARGB_8888), Scene(grid, h > w))
            } finally { pixels.fill(0) }
        }
    }
}

/** One analysis executor per open session. No task sees a raw ImageProxy. */
internal class CounterReader : AutoCloseable {
    private val codes = lazy {
        BarcodeScanning.getClient(BarcodeScannerOptions.Builder().setBarcodeFormats(
            Barcode.FORMAT_EAN_8, Barcode.FORMAT_EAN_13, Barcode.FORMAT_ITF, Barcode.FORMAT_UPC_A).build())
    }
    private val text = lazy { TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS) }
    private val labels = lazy { ImageLabeling.getClient(ImageLabelerOptions.DEFAULT_OPTIONS) }

    private fun <T> await(task: () -> Task<T>): T? = try {
        Tasks.await(task(), LiveCounter.EXPIRY_MS, TimeUnit.MILLISECONDS)
    } catch (_: java.util.concurrent.ExecutionException) { null }
      catch (_: RuntimeException) { null }

    fun read(frame: CounterFrame, valid: () -> Boolean): Observation? {
        if (!valid()) return null
        val image = InputImage.fromBitmap(frame.bitmap, 0)
        val barcodes = await { codes.value.process(image) }?.mapNotNull { barcode ->
            val raw = barcode.rawValue ?: return@mapNotNull null
            when (barcode.format) {
                Barcode.FORMAT_UPC_A -> if (raw.length == 12) "0$raw" else null
                Barcode.FORMAT_ITF -> raw.takeIf { it.length == 14 }
                else -> raw
            }
        }
        if (!valid()) return null
        val lines = await { text.value.process(image) }?.textBlocks?.flatMap { it.lines }
            ?.sortedByDescending { it.boundingBox?.height() ?: 0 }?.map { Candidate(it.text, it.confidence) }
        if (!valid()) return null
        val categories = await { labels.value.process(image) }.orEmpty().take(8).map { Candidate(it.text, it.confidence) }
        return if (valid()) Observation(lines, barcodes, categories) else null
    }

    override fun close() {
        if (codes.isInitialized()) codes.value.close()
        if (text.isInitialized()) text.value.close()
        if (labels.isInitialized()) labels.value.close()
    }
}
