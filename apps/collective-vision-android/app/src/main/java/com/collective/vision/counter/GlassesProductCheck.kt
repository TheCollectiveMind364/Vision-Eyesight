package com.collective.vision.counter

import android.graphics.Bitmap
import android.os.SystemClock.elapsedRealtime
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.collective.vision.auth.ActiveTenantSession
import com.collective.vision.inventory.FileTenantBoundCatalog
import com.collective.vision.inventory.RootedTenantInventoryBytes
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** Optional foreground check. Accept only the already released preview, never raw glasses pixels.
 * The owner calls start, offer and clear on the main thread. No OCR or stock operations here. */
internal class GlassesProductCheck(private val scope: CoroutineScope, private val files: File) {
    private class Attempt {
        val tenant = ActiveTenantSession.context()
        val votes = RepeatedCode()
        val started = elapsedRealtime()
        var next = started
        var finished = false
        var text by mutableStateOf("Hold one barcode steady.")
    }

    private var current by mutableStateOf<Attempt?>(null)
    private var timer: Job? = null
    private var worker: Job? = null
    val message get() = current?.takeIf { it.tenant === ActiveTenantSession.context() }?.text
    fun clear() {
        current = null
        timer?.cancel()
        worker?.cancel()
    }

    fun start() {
        clear()
        val attempt = Attempt()
        current = attempt
        timer = scope.launch {
            delay(8000)
            if (current === attempt) {
                if (!attempt.finished) {
                    attempt.finished = true
                    attempt.text = "I couldn’t read it. Try again here, or use your phone."
                    delay(2500)
                }
                if (current === attempt) clear()
            }
        }
    }

    fun offer(released: Bitmap, captured: Long) {
        val attempt = current ?: return
        if (attempt.tenant !== ActiveTenantSession.context()) { clear(); return }
        if (attempt.finished || captured < attempt.next || worker?.isCompleted == false ||
            elapsedRealtime() - captured !in 0 until 1500L) return
        attempt.next = captured + LiveCounter.READ_MS
        // The preview owner recycles its bitmap on the next frame.
        val copy = released.copy(Bitmap.Config.ARGB_8888, false) ?: return
        worker = scope.launch {
            val obs = withContext(Dispatchers.Default) {
                try {
                    val reader = CounterReader()
                    try { reader.read(CounterFrame.fromUpright(copy), Question.CODE) {
                        attempt.tenant === ActiveTenantSession.context() && elapsedRealtime() - captured in 0 until 2000L
                    } } finally { reader.close() }
                } catch (_: Exception) { null }
            }
            fun fresh() = current === attempt && !attempt.finished &&
                attempt.tenant === ActiveTenantSession.context() &&
                elapsedRealtime() - captured in 0 until 2000L && elapsedRealtime() - attempt.started in 0 until 8000L
            if (!fresh()) return@launch
            val code = obs?.takeUnless { it.unverifiedCode || it.barcodeFailed }?.single
            if (!attempt.votes.read(code, captured) || code == null) {
                attempt.text = if (code == null) "Turn one barcode toward the glasses." else "Hold steady to check again."
                return@launch
            }
            val name = withContext(Dispatchers.IO) {
                val context = attempt.tenant ?: return@withContext null
                if (context !== ActiveTenantSession.context()) return@withContext null
                try {
                    val catalog = FileTenantBoundCatalog(RootedTenantInventoryBytes(files))
                    catalog.matchedName(code, context)
                } catch (_: Exception) { null }
            }
            if (fresh()) {
                attempt.text = name?.let { "Check product · " + LabelCue.display(it) }
                    ?: "Barcode $code · Check the item on the phone."
                attempt.finished = true
            }
        }
    }
}
