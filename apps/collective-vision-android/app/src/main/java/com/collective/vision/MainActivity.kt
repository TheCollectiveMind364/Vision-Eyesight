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
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.rememberScrollState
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
import com.meta.wearable.dat.camera.Camera
import com.meta.wearable.dat.camera.addCamera
import com.meta.wearable.dat.camera.types.StreamConfiguration
import com.meta.wearable.dat.camera.types.StreamState
import com.meta.wearable.dat.camera.types.VideoQuality
import com.meta.wearable.dat.core.Wearables
import com.meta.wearable.dat.core.selectors.AutoDeviceSelector
import com.meta.wearable.dat.core.types.RegistrationState
import com.meta.wearable.dat.core.session.DeviceSession
import com.meta.wearable.dat.core.session.DeviceSessionState
import com.collective.vision.camera.AndroidPhoneCameraSource
import com.collective.vision.camera.DeviceFramePrivacy
import com.collective.vision.camera.FaceBlurCopy
import com.collective.vision.camera.FrameOrientation
import com.collective.vision.camera.FrameRelease
import com.collective.vision.camera.FrameSource
import com.collective.vision.camera.I420FrameConverter
import com.collective.vision.camera.PreviewFrame
import com.collective.vision.session.VisionSessionUiState
import com.collective.vision.session.toVisionSessionUiState
import com.meta.wearable.dat.core.types.Permission
import com.meta.wearable.dat.core.types.PermissionStatus
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.collect
import kotlinx.coroutines.isActive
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
    private var camera: Camera? = null
    private var cameraLabel by mutableStateOf("Camera inactive — no preview running")
    private var statusMessage by mutableStateOf("Grant Bluetooth access to initialize the Meta Wearables connection.")
    private var previewImage by mutableStateOf<ImageBitmap?>(null)
    private var previewBuffer: Bitmap? = null
    private var phoneCameraSource: AndroidPhoneCameraSource? = null
    private var phoneCameraGeneration = 0L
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

    private val phoneCameraPermissionLauncher =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
            if (granted) startPhoneCameraSource() else {
                cameraStartInProgress = false
                cameraLabel = "Phone camera permission denied"
                statusMessage = "Allow camera access in Android Settings to use the built-in phone camera."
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
        lifecycleScope.launch(Dispatchers.Default) {
            DeviceFramePrivacy.gate.warm()
        }
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.BLUETOOTH_CONNECT) == PackageManager.PERMISSION_GRANTED) {
            initializeWearables()
        } else {
            androidPermissionLauncher.launch(arrayOf(Manifest.permission.BLUETOOTH_CONNECT))
        }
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
                    onStartPhoneCamera = ::startPhoneCamera,
                    onPauseVision = ::pauseVision,
                    onCloseEyes = ::closeEyes,
                    onStopVision = ::pauseVision,
                    onOpenInventory = { startActivity(Intent(this, InventoryActivity::class.java)) },
                    onOpenInventorySync = { startActivity(Intent(this, com.collective.vision.inventory.InventorySyncActivity::class.java)) },
                )
            }
        }
    }

    private fun clearLivePreview() {
        clearPreviewBitmap()
        cameraLabel = "Camera inactive — preview cleared"
        statusMessage = "Live view cleared. No residual frame remains."
    }

    private fun clearPreviewBitmap() {
        previewImage = null
        previewBuffer?.recycle()
        previewBuffer = null
        previewActive = false
        DeviceFramePrivacy.gate.clearHeldFaces()
    }

    private fun pauseVision() {
        val stoppedPhoneCamera = phoneCameraSource != null
        phoneCameraGeneration += 1
        phoneCameraSource?.close()
        phoneCameraSource = null
        cameraStartGuard.cancel()
        pendingCameraPermissionToken = null
        cameraStartInProgress = false
        frameJob?.cancel()
        frameJob = null
        streamStateJob?.cancel()
        streamStateJob = null
        camera?.stop()
        camera = null
        cameraStreamState = null
        clearLivePreview()
        statusMessage = when {
            stoppedPhoneCamera && session != null -> "Phone camera stopped. Meta glasses remain connected."
            stoppedPhoneCamera -> "Phone camera stopped. Meta glasses remain optional."
            session != null -> "Camera paused. Glasses remain connected."
            else -> "Camera inactive — no glasses session is connected."
        }
    }

    private fun closeEyes() {
        pauseVision()
        sessionStateJob?.cancel()
        sessionStateJob = null
        sessionErrorJob?.cancel()
        sessionErrorJob = null
        session?.stop()
        session = null
        sessionUiState = VisionSessionUiState.Disconnected
        statusMessage = "Glasses session closed. The preview has been stopped and cleared."
    }

    private fun openEyes() {
        if (!sdkReady) {
            statusMessage = "Wearables SDK is not ready. Grant Bluetooth access and try again."
            return
        }
        if (!registered) {
            statusMessage = "Opening Meta AI registration. Complete the registration flow to connect your glasses."
            Wearables.startRegistration(this)
            return
        }
        if (session != null) {
            statusMessage = "Glasses are already connected. Start Vision to open the camera."
            return
        }
        statusMessage = "Connecting to Meta glasses..."
        Wearables.createSession(AutoDeviceSelector())
            .onSuccess { createdSession ->
                session = createdSession
                sessionStateJob = lifecycleScope.launch {
                    createdSession.state.collect { state ->
                        sessionUiState = state.toVisionSessionUiState()
                        if (state == DeviceSessionState.STARTED) {
                            statusMessage = "Glasses connected. Start Vision to open the camera."
                        } else if (state == DeviceSessionState.STOPPED) {
                            if (session === createdSession) session = null
                            statusMessage = "Glasses session disconnected."
                        }
                    }
                }
                sessionErrorJob = lifecycleScope.launch {
                    createdSession.errors.collect { error ->
                        statusMessage = "Glasses session error: ${error.description}"
                    }
                }
                createdSession.start()
            }
            .onFailure { error, _ ->
                sessionUiState = VisionSessionUiState.Failed
                statusMessage = "Could not connect to glasses: ${error.description}"
            }
    }

    /** Start the Android handset camera without requiring Meta registration or Bluetooth. */
    private fun startPhoneCamera() {
        if (phoneCameraSource != null || cameraStartInProgress) return
        // Only one live source owns the shared preview at a time.
        pauseVision()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            phoneCameraPermissionLauncher.launch(Manifest.permission.CAMERA)
            return
        }
        startPhoneCameraSource()
    }

    private fun startPhoneCameraSource() {
        if (isFinishing || isDestroyed || phoneCameraSource != null) return
        phoneCameraGeneration += 1
        val generation = phoneCameraGeneration
        cameraStartInProgress = true
        clearPreviewBitmap()
        cameraLabel = "Starting Android phone camera…"
        statusMessage = "Starting the built-in camera. Every frame is face-checked before object detection or display."
        val source = AndroidPhoneCameraSource(
            context = this,
            lifecycleOwner = this,
            onFrame = { bitmap, boxes ->
                runOnUiThread {
                    if (generation != phoneCameraGeneration || isFinishing || isDestroyed || phoneCameraSource == null) {
                        bitmap.recycle()
                    } else {
                        previewBuffer?.recycle()
                        previewBuffer = bitmap
                        previewImage = bitmap.asImageBitmap()
                        previewActive = true
                        cameraStartInProgress = false
                        cameraLabel = "Android phone camera live — face blur applied"
                        statusMessage = "Phone camera is live. Face blur is applied before detection and display; detection can miss faces. ${boxes.size} general object categories in the latest frame are not product identities."
                    }
                }
            },
            onError = { message ->
                runOnUiThread {
                    if (generation == phoneCameraGeneration && !isFinishing && !isDestroyed) {
                        if (message.contains("withheld", ignoreCase = true)) clearPreviewBitmap()
                        cameraStartInProgress = false
                        cameraLabel = if (message.contains("withheld", ignoreCase = true)) {
                            "Phone camera frame withheld"
                        } else {
                            "Phone camera status"
                        }
                        statusMessage = message
                    }
                }
            },
        )
        phoneCameraSource = source
        source.start()
    }

    private fun startVision() {
        // Switching to glasses closes the handset source before the shared preview is reused.
        phoneCameraGeneration += 1
        phoneCameraSource?.close()
        phoneCameraSource = null
        clearPreviewBitmap()
        val token = cameraStartGuard.tryAcquire() ?: return
        cameraStartInProgress = true
        if (!sdkReady) {
            statusMessage = "Wearables SDK is not ready."
            finishCameraStart(token)
            return
        }
        if (!registered) {
            statusMessage = "Register Collective Vision with Meta AI first using Open Eyes."
            finishCameraStart(token)
            return
        }
        if (session?.state?.value != DeviceSessionState.STARTED) {
            statusMessage = "Open Eyes and connect to glasses before starting Vision."
            finishCameraStart(token)
            return
        }
        if (camera != null) {
            statusMessage = "Camera stream is already running."
            finishCameraStart(token)
            return
        }
        lifecycleScope.launch {
            Wearables.checkPermissionStatus(Permission.CAMERA)
                .onSuccess { permission ->
                    if (!cameraStartGuard.isCurrent(token)) return@onSuccess
                    if (permission == PermissionStatus.Granted) {
                        startCameraStream(token)
                    } else {
                        pendingCameraPermissionToken = token
                        wearablePermissionPromptOutstanding = true
                        wearablePermissionLauncher.launch(Permission.CAMERA)
                    }
                }
                .onFailure { error, _ ->
                    statusMessage = "Could not check glasses camera permission: ${error.description}"
                    finishCameraStart(token)
                }
        }
    }

    private fun startCameraStream(token: Long) {
        if (!cameraStartGuard.isCurrent(token)) return
        val activeSession = session
        if (activeSession == null || activeSession.state.value != DeviceSessionState.STARTED) {
            statusMessage = "Glasses session is not ready. Open Eyes first."
            finishCameraStart(token)
            return
        }
        attachCameraAndStream(activeSession, token)
    }

    private fun attachCameraAndStream(activeSession: DeviceSession, token: Long) {
        if (!cameraStartGuard.isCurrent(token) || camera != null) return
        activeSession.addCamera(
            StreamConfiguration(videoQuality = VideoQuality.LOW, frameRate = 15),
        ).onSuccess { addedCamera ->
            // A user may pause/close while DAT is still attaching the camera.
            // Never allow a late callback to resurrect a cancelled preview.
            if (!cameraStartGuard.isCurrent(token) || session !== activeSession) {
                addedCamera.stop()
                return@onSuccess
            }
            camera = addedCamera
            cameraStreamState = addedCamera.stream.state.value
            streamStateJob = lifecycleScope.launch {
                addedCamera.stream.state.collect { state ->
                    cameraStreamState = state
                    if (state == StreamState.PAUSED) {
                        clearLivePreview()
                        cameraLabel = "Camera paused by glasses"
                        statusMessage = "The glasses paused video. The connection remains active; waiting for the camera to resume."
                    }
                    if (state == StreamState.STREAMING && !previewActive) {
                        cameraLabel = "Stream connected — waiting for first frame"
                        statusMessage = "Glasses stream connected. Waiting for camera frames."
                    }
                    if (state == StreamState.STOPPED || state == StreamState.CLOSED) {
                        camera = null
                        clearLivePreview()
                        cameraLabel = "Camera inactive — stream stopped"
                        statusMessage = "The glasses camera stream stopped. Start Vision to try again."
                        finishCameraStart(token)
                    }
                }
            }
            frameJob = lifecycleScope.launch(Dispatchers.Default) {
                addedCamera.stream.videoStream.collect { frame ->
                    // Compressed frames are not decoded and are not shown. A later decoder
                    // must pass pixels through FramePrivacyGate before display.
                    if (frame.isCompressed) return@collect
                    val pixels = frameConverter.toArgb(frame.width, frame.height, frame.buffer)
                    if (pixels == null) {
                        withContext(Dispatchers.Main) {
                            cameraLabel = "Stream active — frame format unsupported"
                            statusMessage = "The camera stream is active, but this frame layout could not be decoded. It was not shown."
                            finishCameraStart(token)
                        }
                        return@collect
                    }
                    val decision = try {
                        DeviceFramePrivacy.gate.release(
                            pixels,
                            frame.width,
                            frame.height,
                            source = FrameSource.GLASSES_PREVIEW,
                            rotationDegrees = FrameOrientation.glassesStreamDegrees(),
                        )
                    } finally {
                        // toArgb returns a reused scratch buffer. Wipe the raw samples
                        // after the gate has copied whatever it needed.
                        pixels.fill(0)
                    }
                    if (!coroutineContext.isActive) return@collect
                    withContext(Dispatchers.Main) {
                        if (isFinishing || isDestroyed) return@withContext
                        when (decision) {
                            is FrameRelease.Released -> {
                                val argb = PreviewFrame.argb(decision.frame)
                                val bitmap = try {
                                    Bitmap.createBitmap(
                                        argb,
                                        0,
                                        decision.frame.width,
                                        decision.frame.width,
                                        decision.frame.height,
                                        Bitmap.Config.ARGB_8888,
                                    )
                                } finally {
                                    argb.fill(0)
                                }
                                previewBuffer?.recycle()
                                previewBuffer = bitmap
                                previewImage = bitmap.asImageBitmap()
                                previewActive = true
                                cameraLabel = "Camera live — faces blurred before display"
                                statusMessage = FaceBlurCopy.GLASSES_FLOWING
                                finishCameraStart(token)
                            }
                            is FrameRelease.Withheld -> {
                                if (decision.blackPixels != null) clearPreviewBitmap()
                                cameraLabel = if (decision.blackPixels != null) {
                                    FaceBlurCopy.GLASSES_WITHHELD_LABEL
                                } else {
                                    FaceBlurCopy.GLASSES_DROPPED_LABEL
                                }
                                statusMessage = FaceBlurCopy.withheldStatus(decision.reason)
                                finishCameraStart(token)
                            }
                        }
                    }
                }
            }
            addedCamera.stream.start().onFailure { error, _ ->
                statusMessage = "Could not start glasses camera stream: ${error.description}"
                finishCameraStart(token)
                addedCamera.stop()
                camera = null
            }
        }.onFailure { error, _ ->
            statusMessage = "Could not attach glasses camera: ${error.description}"
            finishCameraStart(token)
        }
    }

    private fun finishCameraStart(token: Long) {
        cameraStartGuard.release(token)
        cameraStartInProgress = false
    }

    private fun initializeWearables() {
        if (sdkReady) return
        Wearables.initialize(applicationContext)
            .onSuccess {
                sdkReady = true
                statusMessage = "Wearables SDK ready. Register with Meta AI to connect glasses."
                lifecycleScope.launch {
                    Wearables.registrationState.collect { state ->
                        registered = state == RegistrationState.REGISTERED
                        if (registered) statusMessage = "Collective Vision is registered with Meta AI."
                    }
                }
                lifecycleScope.launch {
                    Wearables.devices.collect { devices ->
                        deviceCount = devices.size
                    }
                }
            }
            .onFailure { error, _ ->
                sdkReady = false
                statusMessage = "Wearables SDK initialization failed: ${error.description}"
            }
    }

    override fun onDestroy() {
        phoneCameraGeneration += 1
        phoneCameraSource?.close()
        phoneCameraSource = null
        cameraStartGuard.cancel()
        pendingCameraPermissionToken = null
        cameraStartInProgress = false
        frameJob?.cancel()
        streamStateJob?.cancel()
        sessionStateJob?.cancel()
        sessionErrorJob?.cancel()
        camera?.stop()
        camera = null
        session?.stop()
        session = null
        clearLivePreview()
        super.onDestroy()
    }
}

@Composable
fun CollectiveVisionScreen(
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
    onStartPhoneCamera: () -> Unit,
    onPauseVision: () -> Unit,
    onCloseEyes: () -> Unit,
    onStopVision: () -> Unit,
    onOpenInventory: () -> Unit,
    onOpenInventorySync: () -> Unit,
) {
    Surface(modifier = Modifier.fillMaxSize(), color = Color(0xFF090B0D)) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .windowInsetsPadding(WindowInsets.safeDrawing)
                .verticalScroll(rememberScrollState())
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            // Offline banner matching screenshot
            Text(
                text = "OFFLINE MODE · SHARED BUSINESS DATA UNAVAILABLE",
                color = Color(0xFFFFA500),
                fontSize = 12.sp,
                fontWeight = FontWeight.Medium,
                modifier = Modifier.fillMaxWidth()
            )

            // Inventory entry points must remain available in offline mode.
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Button(
                    onClick = onOpenInventory,
                    modifier = Modifier.weight(1f),
                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFFFC247))
                ) {
                    Text("Inventory", color = Color(0xFF241800), fontWeight = FontWeight.Bold)
                }
                OutlinedButton(
                    onClick = onOpenInventorySync,
                    modifier = Modifier.weight(1f)
                ) {
                    Text("Inventory Sync", color = Color(0xFFFFD477))
                }
            }

            // Camera live header
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Camera", color = Color.White, fontWeight = FontWeight.Bold)
                Text(cameraLabel, color = Color(0xFFE0CFA8), fontSize = 14.sp)
            }

            // Live view area — clears to blank with explicit label when previewImage is null
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(280.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(Color(0xFF111519))
                    .border(1.dp, Color(0xFF8A6B32), RoundedCornerShape(12.dp)),
                contentAlignment = Alignment.Center
            ) {
                if (previewImage != null) {
                    Image(
                        bitmap = previewImage,
                        contentDescription = FaceBlurCopy.GLASSES_PREVIEW_DESCRIPTION,
                        modifier = Modifier.fillMaxSize(),
                        contentScale = ContentScale.Crop
                    )
                    // LIVE badge
                    Text(
                        "LIVE",
                        color = Color.White,
                        modifier = Modifier
                            .align(Alignment.TopStart)
                            .padding(8.dp)
                            .background(Color.Red, RoundedCornerShape(4.dp))
                            .padding(horizontal = 8.dp, vertical = 2.dp),
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold
                    )
                } else {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(
                            "PREVIEW CLEARED",
                            color = Color(0xFFFFC247),
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Bold
                        )
                        Spacer(modifier = Modifier.height(8.dp))
                        Text(
                            "No residual image remains.",
                            color = Color(0xFFE0CFA8),
                            fontSize = 14.sp
                        )
                    }
                }
            }

            Text(
                FaceBlurCopy.AIM_AT_PRODUCTS,
                color = Color(0xFFFFC247),
                fontSize = 14.sp,
                fontWeight = FontWeight.Bold,
            )

            Text(
                FaceBlurCopy.GLASSES_PREVIEW_CAPTION,
                color = Color(0xFFE0CFA8),
                fontSize = 12.sp,
            )

            // Status
            Text(statusMessage, color = Color(0xFFE0CFA8), fontSize = 13.sp)

            // Controls matching screenshot
            Button(
                onClick = onOpenEyes,
                modifier = Modifier.fillMaxWidth(),
                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF20252A))
            ) {
                Text("Open Eyes", color = Color(0xFFE0CFA8))
            }

            Button(
                onClick = onStartPhoneCamera,
                modifier = Modifier.fillMaxWidth(),
                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF20252A)),
                enabled = !cameraStartInProgress
            ) {
                Text("Start Phone Camera", color = Color(0xFFE0CFA8))
            }

            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(
                    onClick = onStartVision,
                    modifier = Modifier.weight(1f),
                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF20252A)),
                    enabled = !cameraStartInProgress
                ) {
                    Text("Start Glasses Vision", color = Color(0xFFE0CFA8))
                }
                Button(
                    onClick = onPauseVision,
                    modifier = Modifier.weight(1f),
                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF38290B))
                ) {
                    Text("Pause Vision", color = Color(0xFFFFE2A3))
                }
            }

            Button(
                onClick = onCloseEyes,
                modifier = Modifier.fillMaxWidth(),
                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF38290B))
            ) {
                Text("Close Eyes", color = Color(0xFFFFE2A3))
            }
        }
    }
}
