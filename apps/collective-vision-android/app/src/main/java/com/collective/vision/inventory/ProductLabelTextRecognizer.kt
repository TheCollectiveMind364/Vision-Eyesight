package com.collective.vision.inventory

import android.graphics.Bitmap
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

    /** Reads a frame already released by FramePrivacyGate. This class does not upload or persist it. */
    fun recognize(frame: com.collective.vision.privacy.ReleasedFrame): Task<List<RecognizedProductLabelLine>> {
        val bitmap = frame.toBitmap()
        return recognize(bitmap).addOnCompleteListener { bitmap.recycle() }
    }

    /** Processes the supplied bitmap on device; this class does not upload or persist it. */
    fun recognize(bitmap: Bitmap): Task<List<RecognizedProductLabelLine>> {
        val image = InputImage.fromBitmap(bitmap, 0)
        return recognizer.process(image).continueWith { task ->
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
                        imageWidth = bitmap.width,
                        imageHeight = bitmap.height,
                    )
                }
            }
        }
    }

    fun close() = recognizer.close()
}
