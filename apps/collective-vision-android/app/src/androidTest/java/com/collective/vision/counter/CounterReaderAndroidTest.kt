package com.collective.vision.counter

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.os.SystemClock
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith

/** No camera permission, shop connection or saved photos. Use the same input as the iPhone practice card. */
@RunWith(AndroidJUnit4::class)
class CounterReaderAndroidTest {
    private val code = "0200000000011"

    private fun label(): Bitmap {
        val bitmap = Bitmap.createBitmap(640,480,Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(Color.WHITE)
        canvas.translate(0f,60f)
        canvas.scale(0.5f,0.5f)
        val ink = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.BLACK
            typeface = Typeface.DEFAULT_BOLD
            textSize = 102f
            textAlign = Paint.Align.CENTER
        }
        canvas.drawText("ORBIT OATS",640f,190f,ink)
        canvas.drawText("750 mL",640f,365f,ink)
        val left = listOf("0001101","0011001","0010011","0111101","0100011","0110001","0101111","0111011","0110111","0001011")
        val groups = code.drop(1).map { left[it.digitToInt()] }
        val right = groups.takeLast(6).joinToString("").map { if (it == '1') '0' else '1' }.joinToString("")
        val bits = "101" + groups.take(6).joinToString("") + "01010" + right + "101"
        bits.forEachIndexed { i, bit ->
            if (bit == '1') canvas.drawRect(260f + i*8,435f,268f + i*8,660f,ink)
        }
        return bitmap
    }

    @Test fun bundledModelsReadSyntheticLabelAfterPrivacyCheck() {
        val bitmap = label()
        try {
            CounterReader().use { reader ->
                // ML Kit may need to warm up. Every try must pass the real face gate.
                var released = 0
                val reasons = mutableListOf<String>()
                var decoded = 0
                for (attempt in 1..12) {
                    val checked = CounterFrame.checkUpright(bitmap) { reasons.add(it.name) }
                    if (checked == null) {
                        SystemClock.sleep(300)
                        continue
                    }
                    released++
                    assertNull(reader.read(checked) { false })
                    val start = SystemClock.elapsedRealtime()
                    val observation = try {
                        reader.read(checked) { SystemClock.elapsedRealtime() - start < LiveCounter.EXPIRY_MS }
                    } catch (_: java.util.concurrent.TimeoutException) { null } ?: continue
                    if (observation.single != code) continue
                    decoded++
                    assertTrue(observation.answer(Question.LABEL).contains("ORBIT",ignoreCase=true))
                    assertTrue(observation.answer(Question.SIZE).contains("750"))
                    assertFalse(observation.answer(Question.COUNT).any(Char::isDigit))
                    return
                }
                fail("Synthetic reader unavailable or incorrect at 640x480. Released $released, decoded $decoded. Withheld $reasons")
            }
        } finally { bitmap.recycle() }
    }
}
