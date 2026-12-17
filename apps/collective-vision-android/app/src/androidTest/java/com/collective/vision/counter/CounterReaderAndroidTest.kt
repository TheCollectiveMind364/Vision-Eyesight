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
        val bitmap = Bitmap.createBitmap(1280,720,Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(Color.WHITE)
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

    @Test fun bundledModelsReadLiveCounterLabel() {
        val bitmap = label()
        try {
            CounterReader().use { reader ->
                val view = CounterFrame.fromUpright(bitmap)
                assertNull(reader.read(view) { false })
                var outcome = "No response within the live deadline"
                // A timed-out model may still be loading. Follow real preview and
                // read backpressure instead of counting busy polls as fresh reads.
                val bot = LiveCounter()
                val attempts = mutableListOf<String>()
                val stop = SystemClock.elapsedRealtime() + 30_000L
                while (SystemClock.elapsedRealtime() < stop) {
                    SystemClock.sleep(LiveCounter.PREVIEW_MS)
                    val start = SystemClock.elapsedRealtime()
                    val request = bot.preview(view.scene, start) ?: continue
                    val observation = try {
                        reader.read(view) { SystemClock.elapsedRealtime() - start < LiveCounter.EXPIRY_MS }
                    } catch (_: java.util.concurrent.TimeoutException) { null }
                    val finish = SystemClock.elapsedRealtime()
                    bot.receive(request, observation, finish)
                    val elapsed = finish - start
                    attempts.add("$elapsed ms")
                    if (observation == null || elapsed >= LiveCounter.EXPIRY_MS) {
                        assertNull(bot.answer)
                        continue
                    }
                    bot.ask(Question.LABEL)
                    val name = bot.answer.orEmpty().contains("ORBIT", ignoreCase = true)
                    bot.ask(Question.SIZE)
                    val size = bot.answer.orEmpty().contains("750")
                    bot.ask(Question.CODE)
                    val barcode = bot.answer == "Barcode · $code"
                    bot.ask(Question.COUNT)
                    assertTrue(bot.answer.orEmpty().contains("can’t verify a count"))
                    assertFalse(bot.answer.orEmpty().any(Char::isDigit))
                    if (name && size && barcode) return
                    outcome = "Name=$name size=$size barcode=$barcode"
                }
                fail("Synthetic label check failed. $outcome. $attempts")
            }
        } finally { bitmap.recycle() }
    }
}
