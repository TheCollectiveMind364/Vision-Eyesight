package com.collective.vision.inventory

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch

class InventorySyncActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            val store = remember { InventorySyncCredentialStore(applicationContext) }
            val client = remember { InventorySyncClient() }
            val scope = rememberCoroutineScope()
            var nodeId by remember {
                mutableStateOf(runCatching { store.load()?.nodeId.orEmpty() }.getOrDefault(""))
            }
            var token by remember { mutableStateOf("") }
            var status by remember { mutableStateOf("This Android device has not checked in for inventory sync.") }
            var role by remember { mutableStateOf("Not connected") }
            var busy by remember { mutableStateOf(false) }
            var hasSavedCredentials by remember {
                mutableStateOf(runCatching { store.load() != null }.getOrDefault(false))
            }

            MaterialTheme(
                colorScheme = darkColorScheme(
                    primary = androidx.compose.ui.graphics.Color(0xFFFFC247),
                    background = androidx.compose.ui.graphics.Color(0xFF090B0D),
                    surface = androidx.compose.ui.graphics.Color(0xFF111519),
                    onSurface = androidx.compose.ui.graphics.Color(0xFFF6EBD3),
                ),
            ) {
                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = androidx.compose.ui.graphics.Color(0xFF090B0D),
                ) {
                    Column(
                        modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(20.dp),
                        verticalArrangement = Arrangement.spacedBy(14.dp),
                    ) {
                        Text(
                            "COLLECTIVE VISION",
                            style = MaterialTheme.typography.titleLarge,
                            color = MaterialTheme.colorScheme.primary,
                            fontWeight = FontWeight.ExtraBold,
                        )
                        Text("INVENTORY SYNC • ANDROID", style = MaterialTheme.typography.labelMedium)
                        OutlinedTextField(
                            value = nodeId,
                            onValueChange = { nodeId = it },
                            label = { Text("Provisioned node ID") },
                            modifier = Modifier.fillMaxWidth(),
                            singleLine = true,
                            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.None),
                        )
                        OutlinedTextField(
                            value = token,
                            onValueChange = { token = it },
                            label = { Text("Bearer token") },
                            modifier = Modifier.fillMaxWidth(),
                            singleLine = true,
                            visualTransformation = PasswordVisualTransformation(),
                            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.None),
                        )
                        Button(
                            onClick = {
                                val cleanNodeId = nodeId.trim()
                                val cleanToken = token.trim()
                                if (cleanNodeId.isEmpty() || cleanToken.length < 32) {
                                    status = "Enter the assigned node ID and its bearer token (at least 32 characters)."
                                } else {
                                    try {
                                        store.save(InventorySyncCredentials(cleanNodeId, cleanToken))
                                        nodeId = cleanNodeId
                                        token = ""
                                        hasSavedCredentials = true
                                        status = "Credentials saved in Android Keystore. Checking in…"
                                        checkIn(store, client, scope, { busy = it }, { role = it }, { status = it })
                                    } catch (error: Exception) {
                                        status = error.message ?: "Could not securely save inventory sync credentials."
                                    }
                                }
                            },
                            enabled = !busy,
                            modifier = Modifier.fillMaxWidth(),
                        ) {
                            Text("SAVE CREDENTIALS & CHECK IN")
                        }
                        if (hasSavedCredentials) {
                            OutlinedButton(
                                onClick = {
                                    checkIn(store, client, scope, { busy = it }, { role = it }, { status = it })
                                },
                                enabled = !busy,
                                modifier = Modifier.fillMaxWidth(),
                            ) {
                                Text("SEND HEARTBEAT")
                            }
                            OutlinedButton(
                                onClick = {
                                    store.clear()
                                    nodeId = ""
                                    token = ""
                                    hasSavedCredentials = false
                                    role = "Not connected"
                                    status = "This Android device's saved inventory sync credentials were cleared."
                                },
                                enabled = !busy,
                                modifier = Modifier.fillMaxWidth(),
                            ) {
                                Text("CLEAR SAVED CREDENTIALS")
                            }
                        }
                        Spacer(Modifier.height(4.dp))
                        Text("NODE ROLE", style = MaterialTheme.typography.labelMedium)
                        Text(role, style = MaterialTheme.typography.headlineSmall, color = MaterialTheme.colorScheme.primary)
                        Text(status, style = MaterialTheme.typography.bodyMedium)
                        if (busy) {
                            Text("Contacting inventory sync…", color = MaterialTheme.colorScheme.primary)
                        }
                        Text(
                            "The backend assigns this device's role. This Android app cannot grant itself admin access. Its bearer token is encrypted with Android Keystore and is not shared with the iPhone. Only inventory-related data is exchanged.",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.72f),
                        )
                    }
                }
            }
        }
    }

    private fun checkIn(
        store: InventorySyncCredentialStore,
        client: InventorySyncClient,
        scope: kotlinx.coroutines.CoroutineScope,
        setBusy: (Boolean) -> Unit,
        setRole: (String) -> Unit,
        setStatus: (String) -> Unit,
    ) {
        scope.launch {
            setBusy(true)
            try {
                val credentials = store.load()
                    ?: throw IllegalStateException("No saved inventory sync credentials. Save the provisioned credentials first.")
                val response = client.heartbeat(credentials)
                setRole(if (response.role == "primary_admin") "PRIMARY / ADMIN" else "SECONDARY")
                setStatus("Heartbeat accepted • ${response.status} • ${response.lastSeenAt}")
            } catch (error: Exception) {
                setStatus(error.message ?: "Inventory sync heartbeat failed.")
            } finally {
                setBusy(false)
            }
        }
    }
}
