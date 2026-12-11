package com.collective.vision

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.os.Bundle
import android.os.SystemClock
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.draw.clip
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.border
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.lifecycle.lifecycleScope
import com.meta.wearable.dat.camera.addCamera
import com.meta.wearable.dat.camera.types.StreamConfiguration
import com.meta.wearable.dat.camera.types.StreamState
import com.meta.wearable.dat.camera.types.VideoQuality
import com.meta.wearable.dat.core.Wearables
import com.meta.wearable.dat.core.selectors.AutoDeviceSelector
import com.meta.wearable.dat.core.session.DeviceSession
import com.meta.wearable.dat.core.session.DeviceSessionState
import com.collective.vision.camera.I420FrameConverter
import com.collective.vision.session.VisionSessionUiState
import com.collective.vision.session.toVisionSessionUiState
import com.meta.wearable.dat.core.types.Permission
import com.meta.wearable.dat.core.types.PermissionStatus
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.collect
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class MainActivity : ComponentActivity() {
    private var showAccountAccess by mutableStateOf(true)
    private var sdkReady by mutableStateOf(false)
    private var registered by mutableStateOf(false)
    private var deviceCount by mutableStateOf(0)
    private var sessionUiState by mutableStateOf(VisionSessionUiState.Disconnected)
    private var previewActive by mutableStateOf(false)
    private var cameraStartInProgress by mutableStateOf(false)
    private val cameraStartGuard = CameraStartGuard()
    private var pendingCameraPermissionToken: Long? = null
    private var wearablePermissionPromptOutstanding = false
    private var cameraStreamState: StreamState? = null
    private var cameraLabel by mutableStateOf("Camera inactive — no preview running")
    private var statusMessage by mutableStateOf("Grant Bluetooth access to initialize the Meta Wearables connection.")
    private var previewImage by mutableStateOf<ImageBitmap?>(null)
    private var previewBuffer: Bitmap? = null
    private val frameConverter = I420FrameConverter()

    private var session: DeviceSession? = null
    private var frameJob: Job? = null
    private var sessionStateJob: Job? = null
    private var streamStateJob: Job? = null
    private var sessionErrorJob: Job? = null
    private var closeAfterSessionStops = false
    private var startPreviewAfterSessionStarts = false

    private val androidPermissionLauncher =
        registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { results ->
            if (results.values.all { it }) {
                initializeWearables()
            } else {
                statusMessage = "Bluetooth permission is required to discover and connect to glasses."
            }
        }

    private val wearablePermissionLauncher =
        registerForActivityResult(Wearables.RequestPermissionContract()) { result ->
            wearablePermissionPromptOutstanding = false
            val token = pendingCameraPermissionToken
            pendingCameraPermissionToken = null
            val permission = result.getOrDefault(PermissionStatus.Denied)
            if (token != null && cameraStartGuard.isCurrent(token)) {
                if (permission == PermissionStatus.Granted) {
                    startCameraStream(token)
                } else {
                    finishCameraStart(token)
                    cameraLabel = "Camera inactive — no preview running"
                    statusMessage = "Camera access was not granted in the Meta AI app. No preview is running."
                }
            }
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(
                colorScheme = darkColorScheme(
                    primary = Color(0xFFFFC247),
                    onPrimary = Color(0xFF241800),
                    secondary = Color(0xFFFFD477),
                    onSecondary = Color(0xFF241800),
                    background = Color(0xFF090B0D),
                    onBackground = Color(0xFFF6EBD3),
                    surface = Color(0xFF111519),
                    onSurface = Color(0xFFF6EBD3),
                    surfaceVariant = Color(0xFF20252A),
                    onSurfaceVariant = Color(0xFFE0CFA8),
                    secondaryContainer = Color(0xFF38290B),
                    onSecondaryContainer = Color(0xFFFFE2A3),
                    outline = Color(0xFF8A6B32),
                    error = Color(0xFFB3261E),
                    onError = Color.White,
                    errorContainer = Color(0xFF601410),
                    onErrorContainer = Color(0xFFFFDAD6),
                ),
            ) {
                if (showAccountAccess) {
                    com.collective.vision.auth.AccountAccessScreen(
                        onAuthenticated = { showAccountAccess = false },
                        onContinueOffline = { showAccountAccess = false },
                    )
                } else CollectiveVisionScreen(
                    sdkReady = sdkReady,
                    registered = registered,
                    deviceCount = deviceCount,
                    sessionUiState = sessionUiState,
                    previewActive = previewActive,
                    cameraStartInProgress = cameraStartInProgress,
                    cameraLabel = cameraLabel,
                    statusMessage = statusMessage,
                    previewImage = previewImage,
                    onOpenEyes = ::openEyes,
                    onStartVision = ::startVision,
                    onPauseVision = ::pauseVision,
                    onCloseEyes = ::closeEyes,
                    onStopVision = ::pauseVision,
                    onOpenInventory = { startActivity(Intent(this, InventoryActivity::class.java)) },
                    onOpenHiveNode = { startActivity(Intent(this, com.collective.vision.hive.HiveNodeActivity::class.java)) },
                )
            }
        }
    }

    override fun onStart() {
        super.onStart()
        val permission = Manifest.permission.BLUETOOTH_CONNECT
        if (ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED) {
            initializeWearables()
        } else {
            androidPermissionLauncher.launch(arrayOf(permission))
        }
    }

    private fun initializeWearables() {
        if (sdkReady) return
        try {
            Wearables.initialize(this)
                .onSuccess {
                    sdkReady = true
                    statusMessage = "Meta Wearables is ready. Choose Open Eyes to authorize this app in Meta AI."
                    lifecycleScope.launch {
                        Wearables.registrationState.collect { state ->
                            registered = state.name == "REGISTERED"
                        }
                    }
                    lifecycleScope.launch {
                        Wearables.devices.collect { devices -> deviceCount = devices.size }
                    }
                }
                .onFailure { _, _ ->
                    sdkReady = false
                    registered = false
                    statusMessage = "Could not initialize Meta Wearables. Check the app setup and try again."
                }
        } catch (error: Exception) {
            statusMessage = "Could not initialize Meta Wearables. Check the app setup and try again."
        }
    }

    private fun openEyes() {
        if (!sdkReady) {
            statusMessage = "Bluetooth permission is required before connecting."
            return
        }
        try {
            Wearables.startRegistration(this)
            statusMessage = "Complete the authorization flow in the Meta AI app, then return here."
        } catch (error: Exception) {
            statusMessage = "Could not open Meta AI authorization. Check Developer Mode and app registration."
        }
    }

    private fun startVision() {
        if (!sdkReady || !registered) {
            statusMessage = "Authorize Collective Vision with Meta AI before starting Vision."
            return
        }
        val existing = session
        if (existing != null && sessionUiState == VisionSessionUiState.Active) {
            requestCameraPermissionAndStart()
            return
        }
        if (existing != null) {
            statusMessage = when (sessionUiState) {
                VisionSessionUiState.Connecting -> "Vision is already connecting. Please wait."
                VisionSessionUiState.Paused -> "The glasses paused the session. Wait for the device to resume."
                VisionSessionUiState.Stopping -> "Vision is already closing. Wait for it to stop."
                VisionSessionUiState.Failed -> "The previous session failed. Close Eyes and retry."
                else -> "A glasses session is already in progress. Please wait."
            }
            return
        }

        statusMessage = "Connecting to the selected glasses…"
        sessionUiState = VisionSessionUiState.Connecting
        startPreviewAfterSessionStarts = true
        Wearables.createSession(AutoDeviceSelector()).onSuccess { created ->
            session = created
            sessionStateJob?.cancel()
            sessionStateJob = lifecycleScope.launch {
                created.state.collect { state ->
                    sessionUiState = state.toVisionSessionUiState()
                    when (state) {
                        DeviceSessionState.STARTING -> Unit
                        DeviceSessionState.STARTED -> {
                            if (startPreviewAfterSessionStarts) {
                                startPreviewAfterSessionStarts = false
                                requestCameraPermissionAndStart()
                            }
                        }
                        DeviceSessionState.PAUSED -> Unit
                        DeviceSessionState.STOPPING -> Unit
                        DeviceSessionState.STOPPED -> {
                            sessionUiState = VisionSessionUiState.Disconnected
                            previewActive = false
                            cameraLabel = "Camera inactive — no preview running"
                            previewImage = null
                            previewBuffer = null
                            frameJob?.cancel()
                            frameJob = null
                            streamStateJob?.cancel()
                            streamStateJob = null
                            cameraStreamState = null
                            currentCamera?.close()
                            currentCamera = null
                            finishCameraStart()
                            session = null
                            if (closeAfterSessionStops) {
                                closeAfterSessionStops = false
                                statusMessage = "Session ended. Your app authorization remains active."
                            }
                            sessionErrorJob?.cancel()
                            sessionErrorJob = null
                        }
                        else -> Unit
                    }
                }
            }
            sessionErrorJob?.cancel()
            sessionErrorJob = lifecycleScope.launch {
                created.errors.collect { error ->
                    if (session === created) {
                        statusMessage = "The glasses session was interrupted. Check the device connection and try again."
                    }
                }
            }
            created.start()
        }.onFailure { error, _ ->
            startPreviewAfterSessionStarts = false
            sessionUiState = VisionSessionUiState.Failed
            statusMessage = "Could not connect to the glasses. Check that they are nearby, powered on, and available."
        }
    }

    private fun requestCameraPermissionAndStart() {
        if (wearablePermissionPromptOutstanding) {
            statusMessage = "Finish or dismiss the existing camera permission prompt before retrying."
            return
        }
        val token = cameraStartGuard.tryAcquire() ?: return
        cameraStartInProgress = true
        cameraLabel = "Checking glasses camera permission…"
        lifecycleScope.launch {
            Wearables.checkPermissionStatus(Permission.CAMERA)
                .onSuccess { permission ->
                    if (cameraStartGuard.isCurrent(token)) {
                        if (permission == PermissionStatus.Granted) {
                            startCameraStream(token)
                        } else {
                            statusMessage = "Camera access must be approved in the Meta AI app before preview can start."
                            pendingCameraPermissionToken = token
                            wearablePermissionPromptOutstanding = true
                            try {
                                wearablePermissionLauncher.launch(Permission.CAMERA)
                            } catch (error: Exception) {
                                wearablePermissionPromptOutstanding = false
                                finishCameraStart(token)
                                statusMessage = "Could not open the Meta AI camera permission prompt. Try again."
                            }
                        }
                    }
                }
                .onFailure { error, _ ->
                    finishCameraStart(token)
                    cameraLabel = "Camera inactive — no preview running"
                    statusMessage = "Could not verify camera permission. Check the Meta AI app authorization and try again."
                }
        }
    }

    private fun startCameraStream(token: Long) {
        if (!cameraStartGuard.isCurrent(token)) return
        val activeSession = session
        if (activeSession == null || activeSession.state.value != DeviceSessionState.STARTED) {
            finishCameraStart(token)
            statusMessage = "The glasses session is not active. Reconnect before starting preview."
            return
        }
        if (currentCamera != null ||
            (streamStateJob?.isActive == true && cameraStreamState == StreamState.STREAMING)
        ) {
            finishCameraStart(token)
            return
        }

        statusMessage = "Requesting the glasses camera stream…"
        activeSession.addCamera(
            StreamConfiguration(videoQuality = VideoQuality.LOW, frameRate = 15),
        ).onSuccess { camera ->
            if (!cameraStartGuard.isCurrent(token) ||
                session !== activeSession ||
                activeSession.state.value != DeviceSessionState.STARTED
            ) {
                camera.close()
                finishCameraStart(token)
                return@onSuccess
            }
            currentCamera = camera
            val stream = camera.stream
            streamStateJob?.cancel()
            streamStateJob = lifecycleScope.launch {
                var streamWasActive = false
                var streamWasStopping = false
                stream.state.collect { state ->
                    cameraStreamState = state
                    when (state) {
                        StreamState.STREAMING -> {
                            streamWasStopping = false
                            streamWasActive = true
                            previewActive = true
                            finishCameraStart(token)
                            cameraLabel = "Camera preview active"
                            statusMessage = "Live glasses preview is running on this phone."
                        }
                        StreamState.PAUSED -> {
                            streamWasStopping = false
                            previewActive = false
                            cameraLabel = "Camera paused by device"
                            statusMessage = "The glasses paused the stream. It may resume from the device."
                        }
                        StreamState.STARTING, StreamState.STARTED -> {
                            streamWasStopping = false
                            previewActive = false
                            cameraLabel = "Starting camera preview…"
                        }
                        StreamState.STOPPING -> {
                            streamWasStopping = true
                            previewActive = false
                            cameraLabel = "Stopping camera preview…"
                        }
                        StreamState.STOPPED, StreamState.CLOSED -> {
                            previewActive = false
                            finishCameraStart(token)
                            val wasStopping = streamWasStopping
                            cameraLabel = "Camera inactive — no preview running"
                            previewImage = null
                            previewBuffer = null
                            frameJob?.cancel()
                            frameJob = null
                            if ((streamWasActive || wasStopping) && currentCamera?.stream === stream) {
                                currentCamera?.close()
                                currentCamera = null
                                if (session?.state?.value == DeviceSessionState.STARTED) {
                                    statusMessage = "Preview stopped. The glasses session remains connected."
                                }
                            }
                        }
                        else -> Unit
                    }
                }
            }
            frameJob?.cancel()
            frameJob = lifecycleScope.launch(Dispatchers.Default) {
                var lastFrameMs = 0L
                stream.videoStream.collect { frame ->
                    if (frame.isCompressed) {
                        withContext(Dispatchers.Main) {
                            statusMessage = "Received compressed video. This build expects the SDK's decoded YUV stream."
                        }
                    } else {
                        val now = SystemClock.elapsedRealtime()
                        if (now - lastFrameMs >= 100L) {
                            lastFrameMs = now
                            val pixels = frameConverter.toArgb(frame.width, frame.height, frame.buffer)
                            if (pixels != null) {
                                withContext(Dispatchers.Main) {
                                    var bitmap = previewBuffer
                                    if (bitmap == null || bitmap.width != frame.width || bitmap.height != frame.height) {
                                        bitmap = Bitmap.createBitmap(
                                            frame.width,
                                            frame.height,
                                            Bitmap.Config.ARGB_8888,
                                        )
                                        previewBuffer = bitmap
                                    }
                                    bitmap.setPixels(pixels, 0, frame.width, 0, 0, frame.width, frame.height)
                                    // A fresh lightweight ImageBitmap wrapper invalidates Compose while
                                    // the underlying Android Bitmap is reused for the next frame.
                                    previewImage = bitmap.asImageBitmap()
                                }
                            }
                        }
                    }
                }
            }
            stream.start().onFailure { error, _ ->
                frameJob?.cancel()
                frameJob = null
                streamStateJob?.cancel()
                streamStateJob = null
                camera.close()
                finishCameraStart(token)
                cameraStreamState = null
                if (currentCamera === camera) currentCamera = null
                statusMessage = "The glasses camera could not start. Check camera permission and device availability."
                previewActive = false
                cameraLabel = "Camera inactive — no preview running"
            }
        }.onFailure { error, _ ->
            finishCameraStart(token)
            statusMessage = "Could not open the glasses camera. Check camera permission and device availability."
            previewActive = false
            cameraStreamState = null
            cameraLabel = "Camera inactive — no preview running"
        }
    }

    private fun finishCameraStart(token: Long? = null) {
        if (token == null) {
            cameraStartGuard.cancel()
            pendingCameraPermissionToken = null
        } else {
            val released = cameraStartGuard.release(token)
            if (pendingCameraPermissionToken == token) pendingCameraPermissionToken = null
            if (!released) return
        }
        cameraStartInProgress = false
    }

    private fun pauseVision() {
        val activeSession = session
        if (activeSession == null) {
            statusMessage = "No active glasses session or preview to pause."
            return
        }
        val currentCameraField = currentCamera
        if (currentCameraField == null) {
            // Also cancels a permission check or Meta AI permission prompt that has not
            // produced a camera object yet. Late callbacks check the guard before starting.
            finishCameraStart()
            statusMessage = "Camera startup cancelled. No live preview is active."
            return
        }
        statusMessage = "Stopping camera frames…"
        cameraLabel = "Stopping camera preview…"
        previewImage = null
                            previewBuffer = null
        frameJob?.cancel()
        frameJob = null
        finishCameraStart()
        try {
            currentCameraField.stop()
        } catch (error: Exception) {
            statusMessage = "Camera stop failed. Ending the device session for safety."
            try {
                activeSession.stop()
            } catch (sessionError: Exception) {
                statusMessage = "Camera and session shutdown failed. Close the app and retry before using the glasses again."
            }
            return
        }
    }

    private var currentCamera: com.meta.wearable.dat.camera.Camera? = null

    private fun closeEyes() {
        val activeSession = session
        if (activeSession == null) {
            statusMessage = "No active device session. Your app authorization remains active."
            return
        }
        closeAfterSessionStops = true
        startPreviewAfterSessionStarts = false
        statusMessage = "Closing camera and ending the glasses session…"
        previewImage = null
                            previewBuffer = null
        frameJob?.cancel()
        frameJob = null
        finishCameraStart()
        try {
            currentCamera?.stop()
            activeSession.stop()
        } catch (error: Exception) {
            try {
                activeSession.stop()
                statusMessage = "Camera shutdown reported an issue; closing the session for safety."
            } catch (sessionError: Exception) {
                closeAfterSessionStops = false
                statusMessage = "The glasses session could not be closed cleanly. Try Close Eyes again."
            }
        }
    }

    override fun onStop() {
        if (currentCamera != null) {
            statusMessage = "App moved to background. Stopping camera preview for privacy."
            pauseVision()
        }
        super.onStop()
    }

    override fun onDestroy() {
        frameJob?.cancel()
        finishCameraStart()
        cameraStreamState = null
        streamStateJob?.cancel()
        sessionStateJob?.cancel()
        sessionErrorJob?.cancel()
        currentCamera?.close()
        session?.stop()
        super.onDestroy()
    }

}

@Composable
private fun CollectiveVisionScreen(
    sdkReady: Boolean,
    registered: Boolean,
    deviceCount: Int,
    sessionUiState: VisionSessionUiState,
    previewActive: Boolean,
    cameraStartInProgress: Boolean,
    cameraLabel: String,
    statusMessage: String,
    previewImage: ImageBitmap?,
    onOpenEyes: () -> Unit,
    onStartVision: () -> Unit,
    onPauseVision: () -> Unit,
    onCloseEyes: () -> Unit,
    onStopVision: () -> Unit,
    onOpenInventory: () -> Unit,
    onOpenHiveNode: () -> Unit,
) {
    val hasSession = sessionUiState != VisionSessionUiState.Disconnected
    val coreStatus = when {
        !sdkReady -> "INITIALIZING"
        !registered -> "AWAITING AUTHORIZATION"
        previewActive -> "VISION STREAM ACTIVE"
        hasSession -> "GLASSES CONNECTED"
        else -> "HIVE READY"
    }
    val coreColor = if (previewActive) Color(0xFF9FE3A7) else Color(0xFFFFC247)
    val panelShape = RoundedCornerShape(22.dp)

    Surface(Modifier.fillMaxSize(), color = Color(0xFF080B0E)) {
        Column(
            Modifier.fillMaxSize()
                .drawBehind {
                    val cellWidth = size.width / 4.2f
                    val cellHeight = cellWidth * 0.866f
                    val radius = cellWidth * 0.48f
                    val rows = (size.height / cellHeight).toInt() + 2
                    val columns = (size.width / cellWidth).toInt() + 2
                    for (row in 0 until rows) {
                        for (column in 0 until columns) {
                            val centerX = column * cellWidth + if (row % 2 == 0) 0f else cellWidth / 2f
                            val centerY = row * cellHeight
                            val hexagon = Path().apply {
                                for (vertex in 0..5) {
                                    val angle = Math.PI / 3.0 * vertex - Math.PI / 2.0
                                    val x = centerX + radius * kotlin.math.cos(angle).toFloat()
                                    val y = centerY + radius * kotlin.math.sin(angle).toFloat()
                                    if (vertex == 0) moveTo(x, y) else lineTo(x, y)
                                }
                                close()
                            }
                            drawPath(
                                path = hexagon,
                                color = Color(0x1CFFC247),
                                style = Stroke(width = 1.dp.toPx()),
                            )
                        }
                    }
                }
                .windowInsetsPadding(WindowInsets.safeDrawing)
                .padding(horizontal = 16.dp, vertical = 12.dp),
        ) {
            Column(
                modifier = Modifier.weight(1f).verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                // Brand header
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Box(
                        modifier = Modifier.size(54.dp)
                            .clip(RoundedCornerShape(17.dp))
                            .background(
                                Brush.linearGradient(
                                    listOf(Color(0xFF4A310B), Color(0xFF17130D)),
                                ),
                            )
                            .border(1.dp, Color(0xFFFFC247), RoundedCornerShape(17.dp)),
                        contentAlignment = Alignment.Center,
                    ) {
                        Text("⬡", color = Color(0xFFFFC247), fontSize = 38.sp, fontWeight = FontWeight.Bold)
                    }
                    Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        Text(
                            "COLLECTIVE VISION",
                            color = Color(0xFFFFE2A3),
                            fontSize = 19.sp,
                            fontWeight = FontWeight.ExtraBold,
                            letterSpacing = 1.1.sp,
                        )
                        Text(
                            "POWERED BY THE HIVE",
                            color = Color(0xFFB9985B),
                            fontSize = 10.sp,
                            fontWeight = FontWeight.Bold,
                            letterSpacing = 2.0.sp,
                        )
                    }
                    Text("v0.1", color = Color(0xFF887B62), fontSize = 11.sp)
                }

                // Hive core / live state
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = panelShape,
                    colors = CardDefaults.cardColors(containerColor = Color(0xE6151A1F)),
                ) {
                    Column(
                        modifier = Modifier.fillMaxWidth().padding(18.dp),
                        verticalArrangement = Arrangement.spacedBy(12.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        Text(
                            "HIVE NETWORK",
                            color = Color(0xFFB9985B),
                            fontSize = 10.sp,
                            fontWeight = FontWeight.Bold,
                            letterSpacing = 2.6.sp,
                        )
                        Box(
                            modifier = Modifier.size(112.dp)
                                .clip(RoundedCornerShape(28.dp))
                                .background(
                                    Brush.radialGradient(
                                        listOf(Color(0xFF594018), Color(0xFF211A10), Color(0xFF111519)),
                                    ),
                                )
                                .border(1.dp, Color(0x88FFC247), RoundedCornerShape(28.dp)),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text("⬡", color = coreColor, fontSize = 78.sp, fontWeight = FontWeight.Light)
                        }
                        Text(
                            coreStatus,
                            color = coreColor,
                            fontSize = 17.sp,
                            fontWeight = FontWeight.ExtraBold,
                            letterSpacing = 1.2.sp,
                            modifier = Modifier.semantics {
                                contentDescription = "Hive system status: $coreStatus"
                            },
                        )
                        Text(
                            when {
                                previewActive -> "Your glasses are feeding live vision to this device."
                                !sdkReady -> "Preparing the connection to your wearable."
                                !registered -> "Authorize this app through Meta AI to join the network."
                                else -> "The network is standing by. Start Vision when you're ready."
                            },
                            color = Color(0xFFC4B99F),
                            fontSize = 12.sp,
                            lineHeight = 18.sp,
                        )
                    }
                }

                // At-a-glance network telemetry
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(9.dp),
                ) {
                    HiveMetric(
                        label = "GLASSES",
                        value = deviceCount.toString(),
                        detail = if (deviceCount == 1) "DEVICE FOUND" else "DEVICES FOUND",
                        modifier = Modifier.weight(1f),
                    )
                    HiveMetric(
                        label = "SESSION",
                        value = when (sessionUiState) {
                            VisionSessionUiState.Disconnected -> "OFF"
                            VisionSessionUiState.Connecting -> "LINK"
                            VisionSessionUiState.Active -> "ON"
                            VisionSessionUiState.Paused -> "HOLD"
                            VisionSessionUiState.Stopping -> "END"
                            VisionSessionUiState.Failed -> "ERR"
                        },
                        detail = sessionUiState.label.uppercase(),
                        modifier = Modifier.weight(1f),
                    )
                    HiveMetric(
                        label = "CAMERA",
                        value = if (previewActive) "LIVE" else "OFF",
                        detail = if (previewActive) "STREAMING" else "STANDBY",
                        modifier = Modifier.weight(1f),
                    )
                }

                // Vision feed
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = panelShape,
                    colors = CardDefaults.cardColors(containerColor = Color(0xE6151A1F)),
                ) {
                    Column(
                        Modifier.fillMaxWidth().padding(14.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween,
                        ) {
                            Text(
                                "VISION FEED",
                                color = Color(0xFFFFD477),
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                letterSpacing = 1.8.sp,
                            )
                            Text(
                                if (previewActive) "● LIVE" else "○ STANDBY",
                                color = if (previewActive) Color(0xFF9FE3A7) else Color(0xFF998D75),
                                fontSize = 10.sp,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                        Box(
                            modifier = Modifier.fillMaxWidth()
                                .height(196.dp)
                                .clip(RoundedCornerShape(15.dp))
                                .background(Color(0xFF090D11))
                                .border(1.dp, Color(0xFF55401E), RoundedCornerShape(15.dp)),
                            contentAlignment = Alignment.Center,
                        ) {
                            if (previewImage != null) {
                                Image(
                                    bitmap = previewImage,
                                    contentDescription = "Live camera preview from connected glasses",
                                    modifier = Modifier.fillMaxSize(),
                                    contentScale = ContentScale.Fit,
                                )
                            } else {
                                Column(
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    verticalArrangement = Arrangement.spacedBy(8.dp),
                                ) {
                                    Text("⬡", color = Color(0xFF8D682B), fontSize = 48.sp)
                                    Text(
                                        "NO ACTIVE FEED",
                                        color = Color(0xFFFFD477),
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold,
                                        letterSpacing = 1.6.sp,
                                    )
                                    Text(
                                        "Start Vision to connect the glasses camera",
                                        color = Color(0xFF938873),
                                        fontSize = 10.sp,
                                    )
                                }
                            }
                        }
                        Text(
                            cameraLabel.uppercase(),
                            color = if (previewActive) Color(0xFF9FE3A7) else Color(0xFFA99A7B),
                            fontSize = 10.sp,
                            letterSpacing = 0.6.sp,
                        )
                    }
                }

                // Primary connection and vision controls
                Text(
                    "HIVE CONTROLS",
                    color = Color(0xFFB9985B),
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                    letterSpacing = 2.0.sp,
                )
                Button(
                    onClick = onOpenEyes,
                    enabled = sdkReady && !registered,
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(15.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Color(0xFFFFC247),
                        contentColor = Color(0xFF241800),
                        disabledContainerColor = Color(0xFF4A402D),
                        disabledContentColor = Color(0xFFB7A782),
                    ),
                ) {
                    Text("OPEN EYES  •  AUTHORIZE HIVE", fontWeight = FontWeight.ExtraBold, letterSpacing = 0.7.sp)
                }
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Button(
                        onClick = onStartVision,
                        enabled = registered && !previewActive && !cameraStartInProgress &&
                            sessionUiState in setOf(
                                VisionSessionUiState.Disconnected,
                                VisionSessionUiState.Active,
                                VisionSessionUiState.Failed,
                            ),
                        modifier = Modifier.weight(1f).height(52.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = Color(0xFFB98224),
                            contentColor = Color(0xFF160F03),
                            disabledContainerColor = Color(0xFF34302A),
                            disabledContentColor = Color(0xFF8E8779),
                        ),
                    ) { Text("START VISION", fontWeight = FontWeight.Bold, fontSize = 11.sp) }
                    OutlinedButton(
                        onClick = onPauseVision,
                        enabled = previewActive,
                        modifier = Modifier.weight(1f).height(52.dp),
                        shape = RoundedCornerShape(14.dp),
                    ) { Text("PAUSE VISION", fontWeight = FontWeight.Bold, fontSize = 11.sp) }
                }
                OutlinedButton(
                    onClick = onCloseEyes,
                    enabled = registered || hasSession,
                    modifier = Modifier.fillMaxWidth().height(48.dp),
                    shape = RoundedCornerShape(14.dp),
                ) {
                    Text("CLOSE EYES  •  END SESSION", fontWeight = FontWeight.Bold, letterSpacing = 0.5.sp)
                }

                OutlinedButton(
                    onClick = onOpenInventory,
                    modifier = Modifier.fillMaxWidth().height(48.dp),
                    shape = RoundedCornerShape(14.dp),
                ) {
                    Text("OPEN INVENTORY  •  STOCK & APPROVALS", fontWeight = FontWeight.Bold, letterSpacing = 0.5.sp)
                }

                OutlinedButton(
                    onClick = onOpenHiveNode,
                    modifier = Modifier.fillMaxWidth().height(48.dp),
                    shape = RoundedCornerShape(14.dp),
                ) {
                    Text("HIVE NODE  •  CONNECTION STATUS", fontWeight = FontWeight.Bold, letterSpacing = 0.5.sp)
                }

                // Feedback panel
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(16.dp),
                    colors = CardDefaults.cardColors(containerColor = Color(0xE51B1B17)),
                ) {
                    Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                        Text(
                            "HIVE COMMUNICATION",
                            color = Color(0xFFFFD477),
                            fontSize = 10.sp,
                            fontWeight = FontWeight.Bold,
                            letterSpacing = 1.5.sp,
                        )
                        Text(statusMessage, color = Color(0xFFE5D9C0), fontSize = 12.sp, lineHeight = 18.sp)
                    }
                }
                Text(
                    "PRIVATE BY DESIGN  •  NO RECORDING  •  NO MICROPHONE  •  NO UPLOAD",
                    color = Color(0xFF998D75),
                    fontSize = 9.sp,
                    letterSpacing = 0.4.sp,
                    modifier = Modifier.align(Alignment.CenterHorizontally),
                )
            }

            // Persistent emergency stop remains outside the scrolling content.
            Button(
                onClick = onStopVision,
                enabled = previewActive,
                modifier = Modifier.fillMaxWidth().height(56.dp).padding(top = 6.dp),
                shape = RoundedCornerShape(15.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = Color(0xFFB3261E),
                    contentColor = Color.White,
                    disabledContainerColor = Color(0xFF351D1D),
                    disabledContentColor = Color(0xFFB68B87),
                ),
            ) {
                Text("■   STOP VISION", fontWeight = FontWeight.ExtraBold, letterSpacing = 1.1.sp)
            }
        }
    }
}

@Composable
private fun HiveMetric(
    label: String,
    value: String,
    detail: String,
    modifier: Modifier = Modifier,
) {
    Card(
        modifier = modifier,
        shape = RoundedCornerShape(15.dp),
        colors = CardDefaults.cardColors(containerColor = Color(0xE6151A1F)),
    ) {
        Column(
            Modifier.fillMaxWidth().padding(vertical = 12.dp, horizontal = 9.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(label, color = Color(0xFFB9985B), fontSize = 9.sp, fontWeight = FontWeight.Bold, letterSpacing = 0.8.sp)
            Text(value, color = Color(0xFFFFD477), fontSize = 19.sp, fontWeight = FontWeight.ExtraBold)
            Text(detail, color = Color(0xFF938873), fontSize = 8.sp, fontWeight = FontWeight.Medium)
        }
    }
}
