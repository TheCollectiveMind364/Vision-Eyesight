package com.collective.vision.vision

import android.content.Context
import android.graphics.Bitmap
import android.os.SystemClock
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.objectdetector.ObjectDetector
import java.io.Closeable

/**
 * On-device general-object detector adapter for real decoded camera frames.
 *
 * This intentionally returns category + physical bounds only. COCO category labels are
 * not product/SKU identities and must never be passed directly to PhysicalInstanceTracker
 * as a productKey. Barcode/OCR catalog evidence must resolve a SKU first.
 *
 * The model is expected at app/src/main/assets/efficientdet_lite0_float16.tflite.
 * The adapter fails closed when the model is absent; it never downloads a model or frame.
 */
internal class EfficientDetLiteObjectDetector(
    context: Context,
    modelAssetName: String = MODEL_ASSET_NAME,
    private val minimumConfidence: Float = DEFAULT_MINIMUM_CONFIDENCE,
) : Closeable {
    private val detector: ObjectDetector

    init {
        require(minimumConfidence in 0f..1f)
        val options = ObjectDetector.ObjectDetectorOptions.builder()
            .setBaseOptions(BaseOptions.builder().setModelAssetPath(modelAssetName).build())
            .setRunningMode(RunningMode.VIDEO)
            .setScoreThreshold(minimumConfidence)
            .setMaxResults(MAX_RESULTS)
            .build()
        detector = ObjectDetector.createFromOptions(context.applicationContext, options)
    }

    /**
     * Synchronous VIDEO mode keeps every result paired with its source frame timestamp.
     * Call from a dedicated background dispatcher, never the Android main thread.
     */
    /**
     * Live callers pass a ReleasedFrame from FramePrivacyGate. The bitmap overload
     * stays for that conversion and is not a second camera ingress.
     */
    fun detect(frame: com.collective.vision.privacy.ReleasedFrame, timestampMs: Long = SystemClock.uptimeMillis()): List<DetectedObjectBox> {
        val bitmap = frame.toBitmap()
        return try {
            detect(bitmap, timestampMs)
        } finally {
            bitmap.recycle()
        }
    }

    private fun detect(bitmap: Bitmap, timestampMs: Long = SystemClock.uptimeMillis()): List<DetectedObjectBox> {
        require(!bitmap.isRecycled) { "Cannot detect on a recycled camera frame." }
        require(timestampMs >= 0L) { "Frame timestamp must be non-negative." }
        val image = BitmapImageBuilder(bitmap).build()
        val result = detector.detectForVideo(image, timestampMs)
        return result.detections().mapNotNull { detection ->
            val category = detection.categories().maxByOrNull { it.score() } ?: return@mapNotNull null
            val bounds = detection.boundingBox()
            val left = bounds.left.coerceIn(0f, bitmap.width.toFloat())
            val top = bounds.top.coerceIn(0f, bitmap.height.toFloat())
            val right = bounds.right.coerceIn(left, bitmap.width.toFloat())
            val bottom = bounds.bottom.coerceIn(top, bitmap.height.toFloat())
            if (right <= left || bottom <= top) return@mapNotNull null
            DetectedObjectBox(
                category = category.categoryName().orEmpty(),
                confidence = category.score(),
                left = left / bitmap.width,
                top = top / bitmap.height,
                width = (right - left) / bitmap.width,
                height = (bottom - top) / bitmap.height,
                frameTimestampMs = timestampMs,
            ).takeIf { it.isValid }
        }
    }

    override fun close() = detector.close()

    companion object {
        const val MODEL_ASSET_NAME = "efficientdet_lite0_float16.tflite"
        const val DEFAULT_MINIMUM_CONFIDENCE = 0.50f
        const val MAX_RESULTS = 20
    }
}

/** A general object category and normalized image-space physical bounding box. */
internal data class DetectedObjectBox(
    val category: String,
    val confidence: Float,
    val left: Float,
    val top: Float,
    val width: Float,
    val height: Float,
    val frameTimestampMs: Long,
) {
    val isValid: Boolean
        get() = category.isNotBlank() && confidence.isFinite() && confidence in 0f..1f &&
            left.isFinite() && top.isFinite() && width.isFinite() && height.isFinite() &&
            left >= 0f && top >= 0f && width > 0f && height > 0f &&
            left + width <= 1.0001f && top + height <= 1.0001f && frameTimestampMs >= 0L
}
