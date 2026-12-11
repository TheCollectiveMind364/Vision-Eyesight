package com.collective.vision.inventory

import android.graphics.Bitmap
import com.google.android.gms.tasks.Task
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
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

class ProductLabelTextRecognizer {
    private val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

    /** Processes the supplied bitmap on device; this class does not upload or persist it. */
    fun recognize(bitmap: Bitmap): Task<List<RecognizedProductLabelLine>> {
        val image = InputImage.fromBitmap(bitmap, 0)
        return recognizer.process(image).continueWith { task ->
            val result: Text = task.getResult(Exception::class.java)
            result.textBlocks.flatMap { block ->
                block.lines.mapNotNull { line -> line.toNormalizedLine(bitmap.width, bitmap.height) }
            }
        }
    }

    private fun Text.Line.toNormalizedLine(imageWidth: Int, imageHeight: Int): RecognizedProductLabelLine? {
        val box = boundingBox ?: return null
        if (imageWidth <= 0 || imageHeight <= 0 || text.isBlank()) return null
        return RecognizedProductLabelLine(
            text = text,
            x = (box.left.toFloat() / imageWidth).coerceIn(0f, 1f),
            y = (box.top.toFloat() / imageHeight).coerceIn(0f, 1f),
            width = (box.width().toFloat() / imageWidth).coerceIn(0f, 1f),
            height = (box.height().toFloat() / imageHeight).coerceIn(0f, 1f),
        )
    }

    fun close() = recognizer.close()
}
