package com.collective.vision.inventory

import android.graphics.Bitmap
import com.collective.vision.camera.ReleasedFrame
import com.google.android.gms.tasks.Task
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions

/** OCR evidence only; it must never be treated as a verified product identity. */
data class RecognizedProductLabelLine(
    val text: String,
    /** Normalized rectangle (0...1), origin at the image's top-left. */
    val x: Float,
    val y: Float,
    val width: Float,
    val height: Float,
)

/** Pure coordinate conversion, kept separate so bounds can be unit tested. */
internal fun normalizedProductLabelLine(
    text: String,
    left: Int,
    top: Int,
    width: Int,
    height: Int,
    imageWidth: Int,
    imageHeight: Int,
): RecognizedProductLabelLine? {
    if (imageWidth <= 0 || imageHeight <= 0 || text.isBlank() || width <= 0 || height <= 0) return null
    val x = (left.toFloat() / imageWidth).coerceIn(0f, 1f)
    val y = (top.toFloat() / imageHeight).coerceIn(0f, 1f)
    val right = ((left.toLong() + width.toLong()).toFloat() / imageWidth).coerceIn(x, 1f)
    val bottom = ((top.toLong() + height.toLong()).toFloat() / imageHeight).coerceIn(y, 1f)
    return RecognizedProductLabelLine(
        text = text,
        x = x,
        y = y,
        width = right - x,
        height = bottom - y,
    )
}

class ProductLabelTextRecognizer {
    private val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

    /**
     * Reads a frame [FramePrivacyGate] has already released. The pixel buffer is
     * wiped after it is copied into a bitmap. That bitmap is recycled when
     * recognition finishes. This method does not save or upload the image.
     */
    internal fun recognize(frame: ReleasedFrame): Task<List<RecognizedProductLabelLine>> {
        val bitmap = Bitmap.createBitmap(
            frame.pixels,
            0,
            frame.width,
            frame.width,
            frame.height,
            Bitmap.Config.ARGB_8888,
        )
        frame.pixels.fill(0)
        val image = InputImage.fromBitmap(bitmap, 0)
        return try {
            recognizer.process(image).continueWith { task ->
                try {
                    val result = task.getResult(Exception::class.java)
                    result.textBlocks.flatMap { block ->
                        block.lines.mapNotNull { line ->
                            val box = line.boundingBox ?: return@mapNotNull null
                            normalizedProductLabelLine(
                                text = line.text,
                                left = box.left,
                                top = box.top,
                                width = box.width(),
                                height = box.height(),
                                imageWidth = frame.width,
                                imageHeight = frame.height,
                            )
                        }
                    }
                } finally {
                    bitmap.recycle()
                }
            }
        } catch (error: Exception) {
            bitmap.recycle()
            throw error
        }
    }

    fun close() = recognizer.close()
}
