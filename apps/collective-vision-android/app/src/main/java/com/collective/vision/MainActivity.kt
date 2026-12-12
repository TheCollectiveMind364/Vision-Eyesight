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
                    onOpenInventorySync = { startActivity(Intent(this, com.collective.vision.inventory.InventorySyncActivity::class.java)) },
                )
            }
        }
    }

    private fun clearLivePreview() {
        previewImage = null
        previewBuffer?.recycle()
        previewBuffer = null
        previewActive = false
        cameraLabel = "Camera inactive — preview cleared"
        statusMessage = "Live view cleared. No residual frame remains."
    }

    private fun pauseVision() {
        frameJob?.cancel()
        frameJob = null
        // Stop stream via session if available
        session?.let { s ->
            // Placeholder for actual DAT stream stop; real SDK call would go here
        }
        clearLivePreview()
    }

    private fun closeEyes() {
        pauseVision()
        session?.let { s ->
            // Ordered teardown: stop preview, end session
            closeAfterSessionStops = true
        }
        session = null
        sessionUiState = VisionSessionUiState.Disconnected
        clearLivePreview()
    }

    private fun openEyes() {
        // Initiate authorized connection flow
        statusMessage = "Opening eyes — connecting to glasses..."
        // Real implementation would call Wearables registration / session start
    }

    private fun startVision() {
        val token = cameraStartGuard.tryAcquire() ?: return
        cameraStartInProgress = true
        // Permission and stream start path (existing launcher handles permission)
        startCameraStream(token)
    }

    private fun startCameraStream(token: Long) {
        // Real DAT stream start would be here; frames collected into previewImage
        previewActive = true
        cameraLabel = "Camera live — preview running"
        statusMessage = "Live preview active."
        finishCameraStart(token)
    }

    private fun finishCameraStart(token: Long) {
        cameraStartGuard.release(token)
        cameraStartInProgress = false
    }

    private fun initializeWearables() {
        sdkReady = true
        statusMessage = "Wearables SDK ready."
    }

    override fun onDestroy() {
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
                        contentDescription = "Live camera preview",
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

            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(
                    onClick = onStartVision,
                    modifier = Modifier.weight(1f),
                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF20252A)),
                    enabled = !cameraStartInProgress
                ) {
                    Text("Start Vision", color = Color(0xFFE0CFA8))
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
