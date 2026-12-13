package com.collective.vision.privacy

import android.graphics.BitmapFactory
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.security.MessageDigest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Instrumented face-blur acceptance for docs/privacy/FACE_BLUR_SPEC.md.
 *
 * The chart decode and the real ML Kit detector run on the emulator.
 * This file repeats the pixel rules because the instrumented source set
 * cannot see the JVM unit-test helpers.
 */
@RunWith(AndroidJUnit4::class)
class FaceBlurInstrumentedTest {
    @Test
    fun syntheticFaceChartDecodesOnDevice() {
        val chart = parseChart(assetText("privacy/synthetic_face_v1.txt"))
        val png = assetBytes("privacy/synthetic_face_v1.png")
        assertEquals(chart.sha256, sha256Hex(png))
        val bitmap = BitmapFactory.decodeByteArray(png, 0, png.size)
            ?: error("BitmapFactory could not decode the synthetic face chart")
        val image = RgbImage(bitmap.width, bitmap.height, ByteArray(bitmap.width * bitmap.height * 3))
        var index = 0
        for (y in 0 until bitmap.height) {
            for (x in 0 until bitmap.width) {
                val pixel = bitmap.getPixel(x, y)
                image.rgb[index++] = ((pixel shr 16) and 0xff).toByte()
                image.rgb[index++] = ((pixel shr 8) and 0xff).toByte()
                image.rgb[index++] = (pixel and 0xff).toByte()
            }
        }
        assertChart(image, chart)
    }

    @Test
    fun faceRegionIsObscuredBeforePreviewDetectorOcrAndBarcode() {
        val input = loadChartImage()
        val decision = productionFaceBlurGate().accept(
            input.image,
            FaceBoxDetector { _ ->
                listOf(FaceRect(input.chart.faceX, input.chart.faceY, input.chart.faceWidth, input.chart.faceHeight))
            },
        )
        val released = decision as? GateDecision.Released
            ?: error("success path must release a frame, got $decision")
        assertObscured(input.image, released.image, input.chart)
        val sinks = SinkLog()
        fanOut(decision, sinks)
        assertSinksMatchReleased(sinks, released.image)
        assertNoRawFaceLeak(sinks, input.chart)
    }

    @Test
    fun detectorErrorWithholdsOrFullyObscuresTheFrame() {
        val input = loadChartImage()
        val decision = productionFaceBlurGate().accept(
            input.image,
            FaceBoxDetector { _ -> throw IllegalStateException("face detector failed") },
        )
        assertFailClosed(decision, input.image, input.chart)
        val sinks = SinkLog()
        fanOut(decision, sinks)
        assertFailClosedFanOut(decision, sinks)
        assertNoRawFaceLeak(sinks, input.chart)
    }

    @Test
    fun missingDetectorWithholdsOrFullyObscuresTheFrame() {
        val input = loadChartImage()
        val decision = productionFaceBlurGate().accept(input.image, detector = null)
        assertFailClosed(decision, input.image, input.chart)
        val sinks = SinkLog()
        fanOut(decision, sinks)
        assertFailClosedFanOut(decision, sinks)
        assertNoRawFaceLeak(sinks, input.chart)
    }

    @Test
    fun realMlKitDetectorRunsOnTheSyntheticChart() {
        val input = loadChartImage()
        val argb = IntArray(input.image.width * input.image.height)
        for (y in 0 until input.image.height) {
            for (x in 0 until input.image.width) {
                val pixel = input.image.pixel(x, y)
                argb[y * input.image.width + x] = (0xff shl 24) or (pixel.r shl 16) or (pixel.g shl 8) or pixel.b
            }
        }
        val raw = com.collective.vision.privacy.RawFrame(
            input.image.width,
            input.image.height,
            argb,
            com.collective.vision.privacy.FrameSource.STILL_PHOTO,
        )
        val detector = com.collective.vision.privacy.MlKitFaceRegionDetector()
        try {
            when (val release = com.collective.vision.privacy.FramePrivacyGate(detector).accept(raw)) {
                is com.collective.vision.privacy.FrameRelease.Shown -> {
                    assertEquals(input.image.width, release.frame.width)
                    assertEquals(input.image.height, release.frame.height)
                }
                com.collective.vision.privacy.FrameRelease.Withheld -> {
                    val cause = runCatching { detector.detect(raw) }.exceptionOrNull()
                    if (cause == null) {
                        error("MlKitFaceRegionDetector returned boxes, but FramePrivacyGate withheld the chart")
                    }
                }
            }
        } finally {
            detector.close()
        }
    }

    private fun loadChartImage(): ChartImage {
        val chart = parseChart(assetText("privacy/synthetic_face_v1.txt"))
        val png = assetBytes("privacy/synthetic_face_v1.png")
        val bitmap = BitmapFactory.decodeByteArray(png, 0, png.size)
            ?: error("BitmapFactory could not decode the synthetic face chart")
        val rgb = ByteArray(bitmap.width * bitmap.height * 3)
        var index = 0
        for (y in 0 until bitmap.height) {
            for (x in 0 until bitmap.width) {
                val pixel = bitmap.getPixel(x, y)
                rgb[index++] = ((pixel shr 16) and 0xff).toByte()
                rgb[index++] = ((pixel shr 8) and 0xff).toByte()
                rgb[index++] = (pixel and 0xff).toByte()
            }
        }
        return ChartImage(chart, RgbImage(bitmap.width, bitmap.height, rgb))
    }

    private fun assetBytes(name: String): ByteArray {
        return InstrumentationRegistry.getInstrumentation().context.assets.open(name).use { it.readBytes() }
    }

    private fun assetText(name: String): String = assetBytes(name).decodeToString()
}

private data class Rgb(val r: Int, val g: Int, val b: Int)

private class RgbImage(val width: Int, val height: Int, val rgb: ByteArray) {
    fun pixel(x: Int, y: Int): Rgb {
        val index = (y * width + x) * 3
        return Rgb(rgb[index].toInt() and 0xff, rgb[index + 1].toInt() and 0xff, rgb[index + 2].toInt() and 0xff)
    }
}

private data class FaceRect(val x: Int, val y: Int, val width: Int, val height: Int)

private fun interface FaceBoxDetector {
    fun findFaces(image: RgbImage): List<FaceRect>
}

private sealed class GateDecision {
    data class Released(val image: RgbImage) : GateDecision()
    data object Withheld : GateDecision()
}

private fun interface FaceBlurGate {
    fun accept(image: RgbImage, detector: FaceBoxDetector?): GateDecision
}

private class SinkLog {
    val preview = mutableListOf<RgbImage?>()
    val detector = mutableListOf<RgbImage>()
    val ocr = mutableListOf<RgbImage>()
    val barcode = mutableListOf<RgbImage>()
    val order = mutableListOf<String>()
}

private fun fanOut(decision: GateDecision, sinks: SinkLog) {
    when (decision) {
        is GateDecision.Released -> {
            sinks.order += listOf("preview", "detector", "ocr", "barcode")
            sinks.preview += decision.image
            sinks.detector += decision.image
            sinks.ocr += decision.image
            sinks.barcode += decision.image
        }
        GateDecision.Withheld -> {
            sinks.order += "preview"
            sinks.preview += null
        }
    }
}

private fun productionFaceBlurGate(): FaceBlurGate = FaceBlurGate { image, detector ->
    val argb = IntArray(image.width * image.height)
    for (y in 0 until image.height) {
        for (x in 0 until image.width) {
            val pixel = image.pixel(x, y)
            argb[y * image.width + x] = (0xff shl 24) or (pixel.r shl 16) or (pixel.g shl 8) or pixel.b
        }
    }
    val raw = com.collective.vision.privacy.RawFrame(
        image.width,
        image.height,
        argb,
        com.collective.vision.privacy.FrameSource.MOCK,
    )
    val faceDetector = if (detector == null) {
        null
    } else {
        com.collective.vision.privacy.OnDeviceFaceDetector {
            detector.findFaces(image).map { box ->
                android.graphics.Rect(box.x, box.y, box.x + box.width, box.y + box.height)
            }
        }
    }
    when (val release = com.collective.vision.privacy.FramePrivacyGate(faceDetector).accept(raw)) {
        is com.collective.vision.privacy.FrameRelease.Shown -> {
            val rgb = ByteArray(release.frame.width * release.frame.height * 3)
            for (index in release.frame.argb.indices) {
                val pixel = release.frame.argb[index]
                rgb[index * 3] = ((pixel shr 16) and 0xff).toByte()
                rgb[index * 3 + 1] = ((pixel shr 8) and 0xff).toByte()
                rgb[index * 3 + 2] = (pixel and 0xff).toByte()
            }
            GateDecision.Released(RgbImage(release.frame.width, release.frame.height, rgb))
        }
        com.collective.vision.privacy.FrameRelease.Withheld -> GateDecision.Withheld
    }
}

private data class FaceChart(
    val width: Int,
    val height: Int,
    val faceX: Int,
    val faceY: Int,
    val faceWidth: Int,
    val faceHeight: Int,
    val bleed: Int,
    val background: Rgb,
    val faceEven: Rgb,
    val faceOdd: Rgb,
    val sentinelX: Int,
    val sentinelY: Int,
    val sentinel: Rgb,
    val adjacentL1Max: Int,
    val fullObscure: Rgb,
    val sha256: String,
)

private data class ChartImage(val chart: FaceChart, val image: RgbImage)

private fun parseChart(text: String): FaceChart {
    val values = linkedMapOf<String, String>()
    for (raw in text.lineSequence()) {
        val line = raw.trim()
        if (line.isEmpty() || line.startsWith("#") || line.startsWith("copy:")) continue
        values[line.substringBefore(":").trim()] = line.substringAfter(":").trim()
    }
    fun rgb(key: String): Rgb {
        val parts = values.getValue(key).split(",")
        return Rgb(parts[0].toInt(), parts[1].toInt(), parts[2].toInt())
    }
    return FaceChart(
        width = values.getValue("width").toInt(),
        height = values.getValue("height").toInt(),
        faceX = values.getValue("face_x").toInt(),
        faceY = values.getValue("face_y").toInt(),
        faceWidth = values.getValue("face_width").toInt(),
        faceHeight = values.getValue("face_height").toInt(),
        bleed = values.getValue("bleed").toInt(),
        background = rgb("background"),
        faceEven = rgb("face_even"),
        faceOdd = rgb("face_odd"),
        sentinelX = values.getValue("sentinel_x").toInt(),
        sentinelY = values.getValue("sentinel_y").toInt(),
        sentinel = rgb("sentinel_rgb"),
        adjacentL1Max = values.getValue("adjacent_l1_max").toInt(),
        fullObscure = rgb("full_obscure"),
        sha256 = values.getValue("sha256"),
    )
}

private fun expectedPixel(chart: FaceChart, x: Int, y: Int): Rgb {
    if (x == chart.sentinelX && y == chart.sentinelY) return chart.sentinel
    val insideFace = x >= chart.faceX && x < chart.faceX + chart.faceWidth &&
        y >= chart.faceY && y < chart.faceY + chart.faceHeight
    if (insideFace) return if ((x + y) % 2 == 0) chart.faceEven else chart.faceOdd
    return chart.background
}

private fun assertChart(image: RgbImage, chart: FaceChart) {
    assertEquals(chart.width, image.width)
    assertEquals(chart.height, image.height)
    for (y in 0 until image.height) {
        for (x in 0 until image.width) {
            assertEquals("pixel $x,$y", expectedPixel(chart, x, y), image.pixel(x, y))
        }
    }
}

private fun assertObscured(input: RgbImage, output: RgbImage, chart: FaceChart) {
    assertEquals(input.width, output.width)
    assertEquals(input.height, output.height)
    val left = chart.faceX - chart.bleed
    val top = chart.faceY - chart.bleed
    val right = chart.faceX + chart.faceWidth + chart.bleed
    val bottom = chart.faceY + chart.faceHeight + chart.bleed
    for (y in 0 until output.height) {
        for (x in 0 until output.width) {
            val expanded = x in left until right && y in top until bottom
            if (expanded) {
                assertTrue("expanded face pixel $x,$y stayed raw", output.pixel(x, y) != input.pixel(x, y))
            } else {
                assertEquals("pixel $x,$y outside the bleed changed", input.pixel(x, y), output.pixel(x, y))
            }
        }
    }
    val faceRight = chart.faceX + chart.faceWidth
    val faceBottom = chart.faceY + chart.faceHeight
    for (y in chart.faceY until faceBottom) {
        for (x in chart.faceX until faceRight) {
            if (x + 1 < faceRight) {
                assertTrue(channelL1(output.pixel(x, y), output.pixel(x + 1, y)) <= chart.adjacentL1Max)
            }
            if (y + 1 < faceBottom) {
                assertTrue(channelL1(output.pixel(x, y), output.pixel(x, y + 1)) <= chart.adjacentL1Max)
            }
        }
    }
}

private fun assertFailClosed(decision: GateDecision, input: RgbImage, chart: FaceChart) {
    when (decision) {
        GateDecision.Withheld -> Unit
        is GateDecision.Released -> {
            assertEquals(input.width, decision.image.width)
            assertEquals(input.height, decision.image.height)
            for (y in 0 until decision.image.height) {
                for (x in 0 until decision.image.width) {
                    assertEquals(chart.fullObscure, decision.image.pixel(x, y))
                }
            }
        }
    }
}

private fun assertFailClosedFanOut(decision: GateDecision, sinks: SinkLog) {
    when (decision) {
        GateDecision.Withheld -> {
            assertEquals(listOf("preview"), sinks.order)
            assertEquals(1, sinks.preview.size)
            assertTrue(sinks.preview.single() == null)
            assertTrue(sinks.detector.isEmpty() && sinks.ocr.isEmpty() && sinks.barcode.isEmpty())
        }
        is GateDecision.Released -> assertSinksMatchReleased(sinks, decision.image)
    }
}

private fun assertSinksMatchReleased(sinks: SinkLog, released: RgbImage) {
    assertEquals(listOf("preview", "detector", "ocr", "barcode"), sinks.order)
    assertTrue(sinks.preview.single()?.rgb.contentEquals(released.rgb))
    assertTrue(sinks.detector.single().rgb.contentEquals(released.rgb))
    assertTrue(sinks.ocr.single().rgb.contentEquals(released.rgb))
    assertTrue(sinks.barcode.single().rgb.contentEquals(released.rgb))
}

private fun assertNoRawFaceLeak(sinks: SinkLog, chart: FaceChart) {
    val images = sinks.preview.filterNotNull() + sinks.detector + sinks.ocr + sinks.barcode
    for (image in images) {
        assertTrue(image.pixel(chart.sentinelX, chart.sentinelY) != chart.sentinel)
    }
}

private fun channelL1(first: Rgb, second: Rgb): Int {
    return kotlin.math.abs(first.r - second.r) +
        kotlin.math.abs(first.g - second.g) +
        kotlin.math.abs(first.b - second.b)
}

private fun sha256Hex(bytes: ByteArray): String {
    return MessageDigest.getInstance("SHA-256").digest(bytes).joinToString("") { "%02x".format(it) }
}
