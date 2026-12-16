package com.collective.vision.camera

import com.collective.vision.inventory.ProductLabelTextRecognizer
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class ReleasedFrameAccessTest {
    @Test
    fun releasedFrameCannotBeConstructedOutsideTheGate() {
        val root = mainJavaRoot()
        val calls = root.walkTopDown()
            .filter { it.isFile && it.extension == "kt" }
            .filter { file ->
                file.readText().contains("ReleasedFrame(") && file.name != "FramePrivacyGate.kt"
            }
            .map { it.relativeTo(root).path }
            .toList()
        assertTrue("ReleasedFrame( is only allowed in FramePrivacyGate.kt, found $calls", calls.isEmpty())
        val gate = File(root, "com/collective/vision/camera/FramePrivacyGate.kt").readText()
        assertTrue(gate.contains("ReleasedFrame(blurred, width, height)"))
        assertEquals(1, Regex("""ReleasedFrame\(""").findAll(gate).count())
    }

    @Test
    fun previewAndOcrAcceptOnlyAReleasedFrame() {
        val preview = PreviewFrame::class.java.getDeclaredMethod("argb", ReleasedFrame::class.java)
        assertEquals(ReleasedFrame::class.java, preview.parameterTypes.single())

        val recognize = ProductLabelTextRecognizer::class.java.declaredMethods
            .filter { method ->
                val name = method.name
                (name == "recognize" || name.startsWith("recognize$")) && "lambda" !in name
            }
        assertEquals(1, recognize.size)
        assertEquals(ReleasedFrame::class.java, recognize.single().parameterTypes.single())
    }

    private fun mainJavaRoot(): File {
        val candidates = listOf(
            File("app/src/main/java"),
            File("src/main/java"),
            File("apps/collective-vision-android/app/src/main/java"),
        )
        return candidates.firstOrNull { File(it, "com/collective/vision/camera/FramePrivacyGate.kt").isFile }
            ?: error("Could not find main sources from ${File(".").absolutePath}")
    }
}
