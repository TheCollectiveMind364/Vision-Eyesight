package com.collective.vision

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.collective.vision.session.VisionSessionState

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { MaterialTheme { CollectiveVisionScreen() } }
    }
}

@Composable
private fun CollectiveVisionScreen() {
    var sessionState by remember { mutableStateOf<VisionSessionState>(VisionSessionState.Disconnected) }
    var statusMessage by remember {
        mutableStateOf("Device integration is not configured. No camera activity can start.")
    }
    val connectionLabel = when (sessionState) {
        VisionSessionState.Disconnected -> "Disconnected"
        VisionSessionState.Connected -> "Connected"
        VisionSessionState.SessionActive -> "Session active"
        VisionSessionState.PreviewActive -> "Preview active"
        is VisionSessionState.Failed -> "Error"
    }
    val cameraLabel = if (sessionState == VisionSessionState.PreviewActive) {
        "Camera preview active"
    } else {
        "Camera inactive — no preview running"
    }
    val canStartVision = sessionState == VisionSessionState.SessionActive
    val canPauseVision = sessionState == VisionSessionState.PreviewActive
    val canCloseEyes = sessionState == VisionSessionState.Connected ||
        sessionState == VisionSessionState.SessionActive ||
        sessionState == VisionSessionState.PreviewActive

    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Column(
            modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 24.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text("Collective Vision", fontSize = 28.sp, fontWeight = FontWeight.Bold)
                Text("Powered by The Hive", style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.secondary)
            }
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(18.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
            ) {
                Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("SYSTEM STATUS", style = MaterialTheme.typography.labelMedium)
                    Text(connectionLabel, fontSize = 24.sp, fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.semantics {
                            contentDescription = "Device connection status: $connectionLabel"
                        })
                    Text(cameraLabel, style = MaterialTheme.typography.bodyLarge,
                        modifier = Modifier.semantics { contentDescription = cameraLabel })
                }
            }
            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(18.dp)) {
                Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("VISION PREVIEW", style = MaterialTheme.typography.labelMedium)
                    Text("Preview not available yet", style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.SemiBold)
                    Text(
                        "The authorized Meta Wearables Device Access Toolkit adapter must be integrated before a live glasses preview can be displayed.",
                        style = MaterialTheme.typography.bodyMedium
                    )
                }
            }
            Button(
                onClick = { statusMessage = "Connection unavailable: the Meta DAT adapter has not been integrated." },
                enabled = sessionState == VisionSessionState.Disconnected,
                modifier = Modifier.fillMaxWidth().height(54.dp)
            ) { Text("Open Eyes") }
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                OutlinedButton(
                    onClick = { statusMessage = "Start Vision is unavailable until a device session is confirmed by the adapter." },
                    enabled = canStartVision, modifier = Modifier.weight(1f).height(52.dp)
                ) { Text("Start Vision") }
                OutlinedButton(
                    onClick = { statusMessage = "Pause is unavailable until live preview is implemented." },
                    enabled = canPauseVision, modifier = Modifier.weight(1f).height(52.dp)
                ) { Text("Pause Vision") }
            }
            OutlinedButton(
                onClick = { statusMessage = "Close Eyes will perform ordered teardown after the adapter is implemented." },
                enabled = canCloseEyes, modifier = Modifier.fillMaxWidth().height(52.dp)
            ) { Text("Close Eyes") }
            Button(
                onClick = { statusMessage = "Stop requested. No preview is active in this foundation build." },
                enabled = sessionState == VisionSessionState.PreviewActive,
                modifier = Modifier.fillMaxWidth().height(58.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = MaterialTheme.colorScheme.error,
                    contentColor = MaterialTheme.colorScheme.onError,
                    disabledContainerColor = MaterialTheme.colorScheme.errorContainer,
                    disabledContentColor = MaterialTheme.colorScheme.onErrorContainer
                )
            ) { Text("STOP VISION", fontWeight = FontWeight.Bold) }
            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.secondaryContainer)) {
                Text(statusMessage, Modifier.padding(14.dp), style = MaterialTheme.typography.bodyMedium)
            }
            Text(
                "Privacy first • No recording • No microphone • No upload",
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.secondary,
                modifier = Modifier.align(Alignment.CenterHorizontally)
            )
        }
    }
}
