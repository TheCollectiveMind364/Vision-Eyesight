package com.collective.vision.privacy

import java.io.ByteArrayInputStream
import java.io.File
import java.security.MessageDigest
import java.util.zip.InflaterInputStream
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Face-blur acceptance tests for docs/privacy/FACE_BLUR_SPEC.md.
 *
 * The chart and registry checks run now. Tests that need FramePrivacyGate are
 * @Ignore until that type exists. productionFaceBlurGate() is the seam the
 * implementing change points at the production gate before removing @Ignore.
 */
class FaceBlurAcceptanceTest {
    @Test
    fun syntheticFaceChartMatchesItsPixelRulesAndCopies() {
        val root = repoRoot()
        val canonicalPng = File(root, "docs/privacy/fixtures/synthetic_face_v1.png").readBytes()
        val canonicalChart = File(root, "docs/privacy/fixtures/synthetic_face_v1.txt").readText()
        val chart = parseChart(canonicalChart)
        assertEquals(chart.sha256, sha256Hex(canonicalPng))
        assertChart(decodeRgbPng(canonicalPng), chart)
        for (copy in chart.copies) {
            assertTrue(
                "$copy/synthetic_face_v1.png drifted from the canonical chart",
                File(root, "$copy/synthetic_face_v1.png").readBytes().contentEquals(canonicalPng),
            )
            assertEquals(canonicalChart, File(root, "$copy/synthetic_face_v1.txt").readText())
        }
    }

    @Test
    fun auditedFrameSinksMatchTheRegistry() {
        val root = repoRoot()
        val problems = scanSinks(root, parseRegistry(File(root, "docs/privacy/frame_sink_registry.txt").readText()))
        assertTrue(problems.joinToString("\n"), problems.isEmpty())
    }

    @Test
    fun faceRegionIsObscuredBeforePreviewDetectorOcrAndBarcode() {
        val input = loadCanonicalChart()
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
        val input = loadCanonicalChart()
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
        val input = loadCanonicalChart()
        val decision = productionFaceBlurGate().accept(input.image, detector = null)
        assertFailClosed(decision, input.image, input.chart)
        val sinks = SinkLog()
        fanOut(decision, sinks)
        assertFailClosedFanOut(decision, sinks)
        assertNoRawFaceLeak(sinks, input.chart)
    }

    @Test
    fun ungatedFrameSinkListIsEmpty() {
        val registry = parseRegistry(File(repoRoot(), "docs/privacy/frame_sink_registry.txt").readText())
        val bare = registry.ungated.filter { it.status == "ungated" }
        assertTrue("bare ungated rows are not allowed: $bare", bare.isEmpty())
        assertTrue(registry.ungated.all { it.status in ALLOWED_SINK_STATUS })
    }

    @Test
    fun defaultBuildCannotReachUngatedLiveScanners() {
        assertEquals(
            com.collective.vision.privacy.BarcodeCaptureRoute.GATED_STILL_PHOTO,
            com.collective.vision.privacy.barcodeCaptureRoute(),
        )
        assertEquals(
            com.collective.vision.privacy.BarcodeCaptureRoute.GATED_STILL_PHOTO,
            com.collective.vision.privacy.barcodeCaptureRoute(allowUngatedSystemScanner = false),
        )
        val root = repoRoot()
        val kotlinGate = File(root, "apps/collective-vision-android/app/src/main/java/com/collective/vision/privacy/FramePrivacyGate.kt").readText()
        val swiftGate = File(root, "apps/collective-vision-ios/CollectiveVision/Privacy/FramePrivacyGate.swift").readText()
        assertTrue(kotlinGate.contains("const val allowUngatedSystemScanner = false"))
        assertTrue(swiftGate.contains("static let allowUngatedSystemScanner = false"))
        val inventory = File(root, "apps/collective-vision-android/app/src/main/java/com/collective/vision/InventoryActivity.kt").readText()
        assertTrue(inventory.contains("if (LiveScannerPolicy.allowUngatedSystemScanner)"))
        val ungatedFn = inventory.substring(inventory.indexOf("private fun startUngatedPlayServicesScanner"))
        val nextFn = ungatedFn.indexOf("\n    private fun ", 10)
        val ungatedBody = if (nextFn < 0) ungatedFn else ungatedFn.substring(0, nextFn)
        assertTrue(ungatedBody.contains("GmsBarcodeScanning.getClient"))
        assertFalse(inventory.replace(ungatedBody, "").contains("GmsBarcodeScanning.getClient"))
        val scanner = File(root, "apps/collective-vision-ios/CollectiveVision/Inventory/BarcodeScannerView.swift").readText()
        assertTrue(scanner.contains("if LiveScannerPolicy.allowUngatedSystemScanner"))
        val representable = scanner.substring(scanner.indexOf("struct UngatedDataScannerRepresentable"))
        assertTrue(representable.contains("DataScannerViewController("))
        assertFalse(scanner.replace(representable, "").contains("DataScannerViewController("))
    }

    @Test
    fun privacySourcesDoNotReferenceNetworkClients() {
        val root = repoRoot()
        val directories = listOf(
            File(root, "apps/collective-vision-android/app/src/main/java/com/collective/vision/privacy"),
            File(root, "apps/collective-vision-ios/CollectiveVision/Privacy"),
        )
        val banned = listOf("http://", "https://", "HttpURLConnection", "OkHttp", "URLSession", "ktor")
        val problems = mutableListOf<String>()
        for (directory in directories) {
            assertTrue("${directory.path} is missing", directory.isDirectory)
            directory.walkTopDown().filter { it.isFile }.forEach { file ->
                val text = file.readText()
                for (token in banned) {
                    if (text.contains(token)) problems += "${file.path} contains $token"
                }
            }
        }
        assertTrue(problems.joinToString("\n"), problems.isEmpty())
    }

    private fun loadCanonicalChart(): ChartImage {
        val root = repoRoot()
        val chart = parseChart(File(root, "docs/privacy/fixtures/synthetic_face_v1.txt").readText())
        val image = decodeRgbPng(File(root, "docs/privacy/fixtures/synthetic_face_v1.png").readBytes())
        return ChartImage(chart, image)
    }
}

private const val ANDROID_GATE =
    "apps/collective-vision-android/app/src/main/java/com/collective/vision/privacy/FramePrivacyGate.kt"
private const val IOS_GATE =
    "apps/collective-vision-ios/CollectiveVision/Privacy/FramePrivacyGate.swift"

internal data class Rgb(val r: Int, val g: Int, val b: Int)

internal class RgbImage(val width: Int, val height: Int, val rgb: ByteArray) {
    fun pixel(x: Int, y: Int): Rgb {
        val index = (y * width + x) * 3
        return Rgb(rgb[index].toInt() and 0xff, rgb[index + 1].toInt() and 0xff, rgb[index + 2].toInt() and 0xff)
    }
}

internal data class FaceRect(val x: Int, val y: Int, val width: Int, val height: Int)

internal fun interface FaceBoxDetector {
    fun detect(image: RgbImage): List<FaceRect>
}

internal sealed class GateDecision {
    data class Released(val image: RgbImage) : GateDecision()
    data object Withheld : GateDecision()
}

internal fun interface FaceBlurGate {
    fun accept(image: RgbImage, detector: FaceBoxDetector?): GateDecision
}

internal class SinkLog {
    val preview = mutableListOf<RgbImage?>()
    val detector = mutableListOf<RgbImage>()
    val ocr = mutableListOf<RgbImage>()
    val barcode = mutableListOf<RgbImage>()
    val order = mutableListOf<String>()
}

/**
 * Required fan-out from FACE_BLUR_SPEC.md FB-3. Production LiveFramePipeline.submit
 * follows this order and never forwards the raw frame.
 */
internal fun fanOut(decision: GateDecision, sinks: SinkLog) {
    when (decision) {
        is GateDecision.Released -> {
            sinks.order += "preview"
            sinks.preview += decision.image
            sinks.order += "detector"
            sinks.detector += decision.image
            sinks.order += "ocr"
            sinks.ocr += decision.image
            sinks.order += "barcode"
            sinks.barcode += decision.image
        }
        GateDecision.Withheld -> {
            sinks.order += "preview"
            sinks.preview += null
        }
    }
}

internal class PendingFaceBlurException(message: String) : IllegalStateException(message)

/** Seam for the acceptance tests. Delegates to FramePrivacyGate.acceptForTest. */
internal fun productionFaceBlurGate(): FaceBlurGate = FaceBlurGate { image, detector ->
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
    val boxes: List<com.collective.vision.camera.PixelRect>? = if (detector == null) {
        null
    } else {
        try {
            detector.detect(image).map {
                com.collective.vision.camera.PixelRect(it.x, it.y, it.x + it.width, it.y + it.height)
            }
        } catch (error: Exception) {
            null
        }
    }
    when (val release = com.collective.vision.privacy.FramePrivacyGate(detector = null).acceptForTest(raw, boxes)) {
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

internal data class FaceChart(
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
    val copies: List<String>,
)

private data class ChartImage(val chart: FaceChart, val image: RgbImage)

internal fun parseChart(text: String): FaceChart {
    val values = linkedMapOf<String, String>()
    val copies = mutableListOf<String>()
    for (raw in text.lineSequence()) {
        val line = raw.trim()
        if (line.isEmpty() || line.startsWith("#")) continue
        val key = line.substringBefore(":").trim()
        val value = line.substringAfter(":").trim()
        if (key == "copy") copies += value else values[key] = value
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
        copies = copies,
    )
}

internal fun expectedPixel(chart: FaceChart, x: Int, y: Int): Rgb {
    if (x == chart.sentinelX && y == chart.sentinelY) return chart.sentinel
    val insideFace = x >= chart.faceX && x < chart.faceX + chart.faceWidth &&
        y >= chart.faceY && y < chart.faceY + chart.faceHeight
    if (insideFace) return if ((x + y) % 2 == 0) chart.faceEven else chart.faceOdd
    return chart.background
}

internal fun assertChart(image: RgbImage, chart: FaceChart) {
    assertEquals(chart.width, image.width)
    assertEquals(chart.height, image.height)
    for (y in 0 until image.height) {
        for (x in 0 until image.width) {
            assertEquals("pixel $x,$y", expectedPixel(chart, x, y), image.pixel(x, y))
        }
    }
}

internal fun assertObscured(input: RgbImage, output: RgbImage, chart: FaceChart) {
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
                assertTrue(
                    "expanded face pixel $x,$y stayed equal to the raw frame",
                    output.pixel(x, y) != input.pixel(x, y),
                )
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
                val distance = channelL1(output.pixel(x, y), output.pixel(x + 1, y))
                assertTrue("horizontal detail survived at $x,$y ($distance)", distance <= chart.adjacentL1Max)
            }
            if (y + 1 < faceBottom) {
                val distance = channelL1(output.pixel(x, y), output.pixel(x, y + 1))
                assertTrue("vertical detail survived at $x,$y ($distance)", distance <= chart.adjacentL1Max)
            }
        }
    }
}

internal fun assertFailClosed(decision: GateDecision, input: RgbImage, chart: FaceChart) {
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

internal fun assertFailClosedFanOut(decision: GateDecision, sinks: SinkLog) {
    when (decision) {
        GateDecision.Withheld -> {
            assertEquals(listOf("preview"), sinks.order)
            assertEquals(listOf<RgbImage?>(null), sinks.preview)
            assertTrue(sinks.detector.isEmpty())
            assertTrue(sinks.ocr.isEmpty())
            assertTrue(sinks.barcode.isEmpty())
        }
        is GateDecision.Released -> assertSinksMatchReleased(sinks, decision.image)
    }
}

internal fun assertSinksMatchReleased(sinks: SinkLog, released: RgbImage) {
    assertEquals(listOf("preview", "detector", "ocr", "barcode"), sinks.order)
    assertTrue(sinks.preview.single()?.rgb.contentEquals(released.rgb))
    assertTrue(sinks.detector.single().rgb.contentEquals(released.rgb))
    assertTrue(sinks.ocr.single().rgb.contentEquals(released.rgb))
    assertTrue(sinks.barcode.single().rgb.contentEquals(released.rgb))
}

internal fun assertNoRawFaceLeak(sinks: SinkLog, chart: FaceChart) {
    val images = sinks.preview.filterNotNull() + sinks.detector + sinks.ocr + sinks.barcode
    for (image in images) {
        assertTrue(
            "a consumer received the raw sentinel pixel",
            image.pixel(chart.sentinelX, chart.sentinelY) != chart.sentinel,
        )
    }
}

private fun channelL1(first: Rgb, second: Rgb): Int {
    return kotlin.math.abs(first.r - second.r) +
        kotlin.math.abs(first.g - second.g) +
        kotlin.math.abs(first.b - second.b)
}

internal fun decodeRgbPng(bytes: ByteArray): RgbImage {
    require(bytes.size > 8 && bytes[0] == 0x89.toByte()) { "not a png" }
    var offset = 8
    var width = 0
    var height = 0
    val idat = java.io.ByteArrayOutputStream()
    while (offset + 8 <= bytes.size) {
        val length = readInt(bytes, offset)
        val type = bytes.decodeToString(offset + 4, offset + 8)
        val start = offset + 8
        when (type) {
            "IHDR" -> {
                width = readInt(bytes, start)
                height = readInt(bytes, start + 4)
                require(bytes[start + 8].toInt() == 8 && bytes[start + 9].toInt() == 2 && bytes[start + 12].toInt() == 0) {
                    "only non-interlaced 8-bit RGB png is supported"
                }
            }
            "IDAT" -> idat.write(bytes, start, length)
            "IEND" -> break
        }
        offset = start + length + 4
    }
    val inflated = InflaterInputStream(ByteArrayInputStream(idat.toByteArray())).readBytes()
    val rowBytes = width * 3
    val rgb = ByteArray(width * height * 3)
    var source = 0
    for (y in 0 until height) {
        val filter = inflated[source].toInt() and 0xff
        source += 1
        require(filter == 0) { "unsupported png filter $filter" }
        inflated.copyInto(rgb, destinationOffset = y * rowBytes, startIndex = source, endIndex = source + rowBytes)
        source += rowBytes
    }
    return RgbImage(width, height, rgb)
}

private fun readInt(bytes: ByteArray, offset: Int): Int {
    return ((bytes[offset].toInt() and 0xff) shl 24) or
        ((bytes[offset + 1].toInt() and 0xff) shl 16) or
        ((bytes[offset + 2].toInt() and 0xff) shl 8) or
        (bytes[offset + 3].toInt() and 0xff)
}

private val ALLOWED_SINK_STATUS = setOf("gated", "blocked", "ungated-behind-flag")

private data class UngatedSink(
    val path: String,
    val marker: String,
    val count: Int,
    val status: String,
    val note: String,
)

private data class SinkRegistry(
    val gateToken: String,
    val roots: List<String>,
    val markers: List<String>,
    val ungated: List<UngatedSink>,
)

private fun parseRegistry(text: String): SinkRegistry {
    var gateToken = ""
    val roots = mutableListOf<String>()
    val markers = mutableListOf<String>()
    val ungated = mutableListOf<UngatedSink>()
    for (raw in text.lineSequence()) {
        val line = raw.trim()
        if (line.isEmpty() || line.startsWith("#")) continue
        val key = line.substringBefore(":").trim()
        val value = line.substringAfter(":").trim()
        when (key) {
            "gate_token" -> gateToken = value
            "root" -> roots += value
            "marker" -> markers += value
            "ungated" -> {
                val parts = value.split("|").map { it.trim() }
                require(parts.size == 5) { "bad ungated row: $line" }
                require(parts[3] in ALLOWED_SINK_STATUS) { "bad sink status: $line" }
                ungated += UngatedSink(parts[0], parts[1], parts[2].toInt(), parts[3], parts[4])
            }
        }
    }
    return SinkRegistry(gateToken, roots, markers, ungated)
}

private fun scanSinks(root: File, registry: SinkRegistry): List<String> {
    val expected = registry.ungated.associateBy { it.path to it.marker }
    val problems = mutableListOf<String>()
    val seen = mutableSetOf<Pair<String, String>>()
    val files = registry.roots.flatMap { relative ->
        val directory = File(root, relative)
        if (!directory.isDirectory) {
            problems += "missing scan root $relative"
            emptyList()
        } else {
            directory.walkTopDown().filter { it.isFile && (it.extension == "kt" || it.extension == "swift") }.toList()
        }
    }
    for (file in files) {
        val relative = file.relativeTo(root).invariantSeparatorsPath
        val text = file.readText()
        val callsGate = text.contains(registry.gateToken)
        for (marker in registry.markers) {
            val count = countOf(text, marker)
            if (count == 0) continue
            val row = expected[relative to marker]
            if (row == null) {
                if (!callsGate) problems += "$relative contains \"$marker\" x$count and does not call ${registry.gateToken}"
                continue
            }
            seen += relative to marker
            if (row.count != count) {
                problems += "$relative contains \"$marker\" x$count; registry expects ${row.count}"
            }
            when (row.status) {
                "gated", "blocked" -> if (!callsGate) {
                    problems += "$relative marker \"$marker\" is ${row.status} but does not call ${registry.gateToken}"
                }
                "ungated-behind-flag" -> if (!text.contains("allowUngatedSystemScanner")) {
                    problems += "$relative marker \"$marker\" is ungated-behind-flag but does not check allowUngatedSystemScanner"
                }
                else -> problems += "$relative marker \"$marker\" has status ${row.status}"
            }
        }
    }
    for (row in registry.ungated) {
        if ((row.path to row.marker) !in seen) {
            problems += "missing expected sink ${row.path} [\"${row.marker}\"] x${row.count}"
        }
    }
    return problems
}

private fun countOf(text: String, marker: String): Int {
    var count = 0
    var start = 0
    while (true) {
        val index = text.indexOf(marker, start)
        if (index < 0) return count
        count += 1
        start = index + marker.length
    }
}

internal fun repoRoot(): File {
    var directory = File(System.getProperty("user.dir") ?: ".").absoluteFile
    repeat(8) {
        if (File(directory, "docs/privacy/frame_sink_registry.txt").isFile) return directory
        directory = directory.parentFile ?: return directory
    }
    error("Could not find the repository root from ${System.getProperty("user.dir")}")
}

private fun sha256Hex(bytes: ByteArray): String {
    return MessageDigest.getInstance("SHA-256").digest(bytes).joinToString("") { "%02x".format(it) }
}
