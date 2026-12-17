package com.collective.vision.counter

import android.Manifest
import com.collective.vision.auth.ActiveTenantSession
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock.elapsedRealtime
import android.util.Size
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/** Private, read-only practice. Separate from inventory, Meta sessions and the single-shot scanner. */
class AskCameraActivity : ComponentActivity() {
    private val ui = Handler(Looper.getMainLooper())
    private var live by mutableStateOf<Feed?>(null)
    private var status by mutableStateOf("Allow the camera to read a label.")
    private var input by mutableStateOf("")
    private var firstOpen = true
    private var permissionPending = false
    private val permission = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (!permissionPending) return@registerForActivityResult
        permissionPending = false
        if (!granted) status = "Allow camera access in Settings, then start again."
        else if (lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED)) begin()
        else status = "Camera allowed. Tap Start camera."
    }

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        firstOpen = state == null
        setContent {
            MaterialTheme(colorScheme = darkColorScheme(primary = Color(0xFFD5AD69))) {
                Surface(Modifier.fillMaxSize()) { Screen() }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        if (firstOpen) { firstOpen = false; begin() }
    }

    override fun onPause() {
        if (live != null) stop()
        super.onPause()
    }

    override fun onStop() {
        permissionPending = false
        if (live != null) stop()
        super.onStop()
    }

    private fun begin() {
        if (live != null || permissionPending || !lifecycle.currentState.isAtLeast(Lifecycle.State.STARTED)) return
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            permissionPending = true
            permission.launch(Manifest.permission.CAMERA)
            return
        }
        status = "Starting camera…"
        val feed = Feed()
        live = feed
        feed.start()
    }

    private fun stop(message: String = "Camera stopped. This session has been cleared.") {
        val previous = live
        live = null
        previous?.close()
        input = ""
        status = message
    }

    private inner class Feed {
        // Never use the standalone demo library in a signed-in business.
        private val scope = ActiveTenantSession.context()
        private fun sameScope() = scope === ActiveTenantSession.context()
        val bot = LiveCounter(if (scope != null) null else try {
            PracticeShelf(noBackupFilesDir) { sameScope() }
        } catch (_: Exception) { null })
        var frame by mutableStateOf<CounterFrame?>(null)
        var revision by mutableIntStateOf(0)
        var removal by mutableStateOf<PracticeProfile?>(null)
        var feedback by mutableStateOf("")
        private val reader = CounterReader()
        private val previewQueue = Executors.newSingleThreadExecutor()
        private val readQueue = Executors.newSingleThreadExecutor()
        private val delivering = AtomicBoolean(false)
        private var provider: ProcessCameraProvider? = null
        private var useCase: ImageAnalysis? = null
        @Volatile private var closed = false
        @Volatile private var generation = 0L
        private var previous = 0L
        private var lastFrame = elapsedRealtime()
        private var feedbackUntil = 0L

        private val watchdog = object : Runnable {
            override fun run() {
                if (live !== this@Feed) return
                if (!sameScope()) { stop(); return }
                val now = elapsedRealtime()
                val lag = now - lastFrame
                if (lag > CounterSessionPolicy.START_TIMEOUT_MS || bot.pending?.let { now - it.start > CounterSessionPolicy.READ_TIMEOUT_MS } == true) {
                    stop("The camera stopped responding. Start again.")
                    return
                }
                if (lag > CounterSessionPolicy.STALE_PREVIEW_MS && frame != null) hide("Waiting for a fresh view.")
                bot.expire(now)
                if (feedbackUntil <= now) feedback = ""
                checkDialogs()
                revision++
                ui.postDelayed(this, 500L)
            }
        }

        @Suppress("DEPRECATION")
        fun start() {
            ui.postDelayed(watchdog, 500L)
            val future = try { ProcessCameraProvider.getInstance(applicationContext) }
                catch (_: Exception) { stop("Camera unavailable."); return }
            future.addListener({
                if (live === this && !closed) {
                    try {
                        val camera = future.get()
                        val analysis = ImageAnalysis.Builder().setTargetResolution(Size(1280,720))
                            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST).build()
                        provider = camera
                        useCase = analysis
                        analysis.setAnalyzer(previewQueue) { image ->
                            try {
                                val time = elapsedRealtime()
                                if (closed || time - previous < LiveCounter.PREVIEW_MS ||
                                    !delivering.compareAndSet(false, true)) return@setAnalyzer
                                previous = time
                                val frame = try { CounterFrame.fromCamera(image) } catch (_: Exception) { null }
                                ui.post {
                                    try {
                                        if (live === this && !closed) show(frame, time)
                                    } finally { delivering.set(false) }
                                }
                            } finally { image.close() }
                        }
                        camera.bindToLifecycle(this@AskCameraActivity, CameraSelector.DEFAULT_BACK_CAMERA, analysis)
                    } catch (_: Exception) { stop("Rear camera unavailable. Check access and try again.") }
                }
            }, ContextCompat.getMainExecutor(this@AskCameraActivity))
        }

        private fun hide(message: String) {
            generation++
            bot.shield()
            removal = null
            feedback = ""
            frame = null
            status = message
            revision++
        }

        private fun show(view: CounterFrame?, time: Long) {
            if (!sameScope()) { stop(); return }
            if (view == null || elapsedRealtime() - time >= CounterSessionPolicy.STALE_PREVIEW_MS) {
                if (view == null) lastFrame = elapsedRealtime()
                hide("Waiting for a fresh frame.")
                return
            }
            lastFrame = time
            frame = view
            val request = bot.preview(view.scene, time)
            checkDialogs()
            revision++
            if (request == null) return
            val current = generation
            readQueue.execute {
                val result = try {
                    reader.read(view, request.intent) { !closed && generation == current && elapsedRealtime() - time < LiveCounter.EXPIRY_MS }
                } catch (_: Exception) { null }
                ui.post {
                    if (live === this && !closed) {
                        if (!sameScope()) { stop(); return@post }
                        bot.receive(request, result, elapsedRealtime())
                        bot.holdFront(elapsedRealtime())
                        checkDialogs()
                        revision++
                    }
                }
            }
        }

        private fun checkDialogs() {
            bot.nameNotice?.let {
                feedback = it
                feedbackUntil = elapsedRealtime() + 5000
                bot.clearNameNotice()
            }
            if (removal != bot.savedCard) removal = null
        }

        fun submit(item: FrontDraft, name: String, persist: Boolean) {
            if (live !== this || !sameScope()) { if (live === this) stop(); return }
            bot.submitName(item, name, persist, elapsedRealtime())
            checkDialogs()
            revision++
        }

        fun forget(card: PracticeProfile) {
            if (live !== this || !sameScope()) return
            removal = null
            feedback = if (bot.forget(card, elapsedRealtime())) "Removed from practice." else "Show the saved barcode again."
            feedbackUntil = elapsedRealtime() + 3000
            revision++
        }

        fun close() {
            closed = true
            generation++
            ui.removeCallbacks(watchdog)
            frame = null
            bot.stop()
            useCase?.let { analysis -> analysis.clearAnalyzer(); provider?.unbind(analysis) }
            previewQueue.shutdown()
            readQueue.execute { reader.close() }
            readQueue.shutdown()
        }
    }

    @Composable private fun Screen() {
        val feed = live
        val picture = feed?.frame
        val revision = feed?.revision ?: 0
        Column(Modifier.safeDrawingPadding().imePadding().verticalScroll(rememberScrollState()).padding(16.dp),
               verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                TextButton(onClick = { stop(); finish() }) { Text("Close") }
                Text("Ask camera", Modifier.weight(1f), style = MaterialTheme.typography.titleLarge)
                if (feed != null) TextButton(onClick = { stop() }) { Text("Stop") }
            }
            Box(Modifier.fillMaxWidth().height(if (feed?.bot?.editingName == true) 150.dp else 290.dp).background(Color.Black), contentAlignment = Alignment.Center) {
                if (picture != null) {
                    Image(picture.bitmap.asImageBitmap(), "Live product view", Modifier.fillMaxSize())
                    Text("● Live", Modifier.align(Alignment.TopStart).background(Color.Black).padding(8.dp))
                } else Text(status, Modifier.padding(16.dp))
            }
            if (feed == null) Button(onClick = ::begin) { Text("Start camera") }
            else if (picture != null) Answer(feed, revision)
            if (feed != null) {
                Text(feed.bot.shelfCount?.let { "Practice library · $it of 128 saved on this phone" }
                    ?: "Practice library unavailable · Session only", style = MaterialTheme.typography.labelMedium)
            }
            Text("Practice only. Keep people and private details out of view. Saved labels stay on this phone. Nothing changes stock. No photos are saved.",
                 style = MaterialTheme.typography.bodySmall)
        }
    }

    @Composable private fun Answer(feed: Feed, @Suppress("UNUSED_PARAMETER") revision: Int) {
        val bot = feed.bot
        val code = bot.comparison
        val draft = bot.draft
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Counter · " + bot.question.title, color = MaterialTheme.colorScheme.primary)
                if (draft != null && (bot.editingName || bot.awaitingCode != null)) NamePicker(feed, draft, bot.awaitingCode)
                else if (draft != null) {
                    val reading = bot.scanningFront(elapsedRealtime())
                    Text(if (!reading) "Last reading" else if (draft.incomplete) "Still looking for the full name" else "Best reading so far")
                    Text(draft.proposedName, style = MaterialTheme.typography.titleLarge)
                    if (reading) Text("Keep the flavor and size in view, or lower the phone to review.", style = MaterialTheme.typography.bodySmall)
                    key(draft) {
                        Button(onClick = { bot.editFront(draft, elapsedRealtime()); feed.revision++ }) { Text("Use or edit name") }
                    }
                    TextButton(onClick = { bot.cancel(); feed.revision++ }) { Text("Cancel comparison") }
                }
                else if (code == null) {
                    Text(bot.answer ?: if (bot.pending != null) "Reading… Keep the label steady."
                         else "Hold one product steady. I’ll read it as you turn it.")
                    bot.savedCard?.let { card ->
                        TextButton(onClick = { feed.removal = card }) { Text("Forget this product") }
                    }
                    bot.comparable?.let { value ->
                        Button(onClick = { bot.compare(value, elapsedRealtime()); feed.revision++ }) { Text("Check front label") }
                    }
                } else {
                    val partial = bot.partial
                    if (partial != null) {
                        Text("I can read “" + partial.proposedName + "”.")
                        Text("Show the flavor or product name. I’m still reading.")
                    } else {
                        Text("Show the front of this package, including the flavor or product name.")
                    }
                    Text("Barcode · $code")
                    TextButton(onClick = { bot.cancel(); feed.revision++ }) { Text("Cancel comparison") }
                }
                if (feed.feedback.isNotEmpty()) Text(feed.feedback)
            }
        }
        if (draft != null) return
        Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Question.entries.filter { it != Question.OTHER }.forEach { q ->
                FilterChip(selected = bot.question == q, onClick = { bot.ask(q); feed.revision++ }, label = { Text(q.title) })
            }
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            OutlinedTextField(value = input, onValueChange = { if (it.toByteArray().size <= CounterSessionPolicy.MAX_QUESTION_BYTES) input = it },
                label = { Text("Ask about this product") }, singleLine = true, modifier = Modifier.weight(1f))
            TextButton(enabled = input.isNotBlank(), onClick = { bot.ask(Question.parse(input)); input = ""; feed.revision++ }) { Text("Ask") }
        }
        feed.removal?.let { card ->
            AlertDialog(onDismissRequest = { feed.removal = null }, title = { Text("Remove this practice product?") },
                text = { Text("${card.summary}\nBarcode · ${card.code}") },
                confirmButton = { TextButton(onClick = { feed.forget(card) }) { Text("Forget on this phone") } },
                dismissButton = { TextButton(onClick = { feed.removal = null }) { Text("Cancel") } })
        }
    }

    @Composable private fun NamePicker(feed: Feed, item: FrontDraft, waiting: PracticeProfile?) {
        val bot = feed.bot
        var name by remember(item) { mutableStateOf(if (item.incomplete) "" else item.proposedName) }
        val focus = androidx.compose.ui.platform.LocalFocusManager.current
        fun confirm(persist: Boolean) {
            focus.clearFocus()
            feed.submit(item, name, persist)
        }
        if (waiting != null) {
            Text("Show the same barcode again", style = MaterialTheme.typography.titleMedium)
            Text(waiting.summary)
            Text("I’ll finish when the code matches. Nothing saved yet.")
            Text(waiting.code)
        } else {
            Text(if (item.incomplete) "Complete the product name" else "Check the name",
                style = MaterialTheme.typography.titleMedium)
            val approved = item.profile(name)
            OutlinedTextField(value = name, onValueChange = { if (it.toByteArray().size <= 160) name = it },
                label = { Text("Enter or edit product name") }, singleLine = true,
                modifier = Modifier.fillMaxWidth(), isError = name.isNotEmpty() && approved == null,
                keyboardOptions = androidx.compose.foundation.text.KeyboardOptions(autoCorrectEnabled = false))
            if (name.isNotEmpty() && approved == null)
                Text("Use a short product name without measurements, links or private details.", style = MaterialTheme.typography.bodySmall)
            Text(listOf("Barcode · " + item.code, item.size, if (item.kind.isEmpty()) "" else "Possible " + item.kind)
                .filter { it.isNotEmpty() }.joinToString(" · "), style = MaterialTheme.typography.bodySmall)
            if ((bot.shelfCount ?: 128) < 128) {
                Text("Only confirm the same package. Anyone using practice on this phone can see saved labels.",
                     style = MaterialTheme.typography.bodySmall)
                Button(enabled = approved != null, onClick = { confirm(true) }) { Text("Remember on this phone") }
            }
            TextButton(enabled = approved != null, onClick = { confirm(false) }) { Text("Use name for this session") }
            TextButton(onClick = { focus.clearFocus(); bot.retryFront(item, elapsedRealtime()); feed.revision++ }) {
                Text("Read front again")
            }
        }
        TextButton(onClick = { focus.clearFocus(); bot.cancel(); feed.revision++ }) { Text("Cancel comparison") }
    }
}
