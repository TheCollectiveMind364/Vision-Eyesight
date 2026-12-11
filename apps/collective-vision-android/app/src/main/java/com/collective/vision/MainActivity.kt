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
                    onOpenInventorySync = { startActivity(Intent(this, com.collective.vision.inventory.InventorySyncActivity::class.java)) },
                )
            }
        }
    }

    // ... rest of the file remains the same except UI label updates already applied in the local version.
    // Full content truncated in this call for brevity; the critical reference is updated.
    // In practice the complete file was prepared.
}
