package com.collective.vision.hive

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.layout.Row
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
import org.json.JSONObject

internal fun isRetryableHiveFailure(error: Throwable): Boolean {
    if (error is java.io.IOException) return true
    val statusCode = Regex("HTTP (\\d{3})").find(error.message.orEmpty())
        ?.groupValues?.getOrNull(1)?.toIntOrNull() ?: return false
    return statusCode == 408 || statusCode == 429 || statusCode >= 500
}

class HiveNodeActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            val store = remember { HiveNodeCredentialStore(applicationContext) }
            val client = remember { HiveNodeClient() }
            val scope = rememberCoroutineScope()
            var nodeId by remember {
                mutableStateOf(runCatching { store.load()?.nodeId.orEmpty() }.getOrDefault(""))
            }
            var token by remember { mutableStateOf("") }
            var recipientNodeId by remember { mutableStateOf("") }
            var messageBody by remember { mutableStateOf("") }
            var queuedMessageCount by remember {
                mutableStateOf(runCatching { store.queuedSignedMessages().size }.getOrDefault(0))
            }
            var status by remember { mutableStateOf("This Android device has not checked in with Hive.") }
            var role by remember { mutableStateOf("Not connected") }
            var inboxMessages by remember { mutableStateOf<List<HiveInboxMessage>>(emptyList()) }
            var inboxNextCursor by remember { mutableStateOf<String?>(null) }
            var busy by remember { mutableStateOf(false) }
            var hasSavedCredentials by remember {
                mutableStateOf(runCatching { store.load() != null }.getOrDefault(false))
            }
            var signingPublicKey by remember {
                mutableStateOf(
                    runCatching {
                        if (hasSavedCredentials) store.loadOrCreateSigningIdentity().publicKeyBase64 else ""
                    }.getOrDefault("")
                )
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
                        Text("HIVE NODE • ANDROID SECONDARY", style = MaterialTheme.typography.labelMedium)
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
                                        store.save(HiveNodeCredentials(cleanNodeId, cleanToken))
                                        nodeId = cleanNodeId
                                        token = ""
                                        hasSavedCredentials = true
                                        signingPublicKey = store.loadOrCreateSigningIdentity().publicKeyBase64
                                        status = "Credentials and Ed25519 signing identity saved securely. Checking in…"
                                        checkIn(
                                            store, client, scope,
                                            { busy = it }, { role = it }, { status = it },
                                            { page ->
                                                inboxMessages = page.messages
                                                inboxNextCursor = page.nextCursor
                                            },
                                            { signingPublicKey = it },
                                            { queuedMessageCount = it },
                                        )
                                    } catch (error: Exception) {
                                        status = error.message ?: "Could not securely save Hive credentials."
                                    }
                                }
                            },
                            enabled = !busy,
                            modifier = Modifier.fillMaxWidth(),
                        ) {
                            Text("SAVE CREDENTIALS & CHECK IN")
                        }
                        if (hasSavedCredentials) {
                            Text("SEND A SIGNED HIVE MESSAGE", style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.primary)
                            OutlinedTextField(
                                value = recipientNodeId,
                                onValueChange = { recipientNodeId = it },
                                label = { Text("Recipient node ID") },
                                modifier = Modifier.fillMaxWidth(),
                                singleLine = true,
                            )
                            OutlinedTextField(
                                value = messageBody,
                                onValueChange = { messageBody = it },
                                label = { Text("Message") },
                                modifier = Modifier.fillMaxWidth(),
                                minLines = 2,
                            )
                            Button(
                                onClick = {
                                    scope.launch {
                                        busy = true
                                        var signedEnvelope: JSONObject? = null
                                        try {
                                            val credentials = store.load()
                                                ?: throw IllegalStateException("No saved Hive credentials.")
                                            val body = messageBody.trim()
                                            require(body.isNotEmpty()) { "Enter a message before sending." }
                                            val envelope = store.createSignedMessageEnvelope(
                                                senderNodeId = credentials.nodeId,
                                                recipientNodeId = recipientNodeId.trim(),
                                                scope = "messages",
                                                payloadSchema = "collective.message.text.v1",
                                                data = JSONObject().put("body", body),
                                            )
                                            signedEnvelope = envelope
                                            val response = client.submitMessage(credentials, envelope)
                                            messageBody = ""
                                            queuedMessageCount = store.queuedSignedMessages().size
                                            status = "Message ${response.messageId} accepted by Hive as ${response.status}."
                                        } catch (error: Exception) {
                                            val pending = signedEnvelope
                                            if (pending != null && isRetryableHiveFailure(error)) {
                                                try {
                                                    store.enqueueSignedMessage(pending)
                                                    queuedMessageCount = store.queuedSignedMessages().size
                                                    status = "Network unavailable. Message saved in the encrypted outbox; it has NOT been delivered and will retry on the next check-in."
                                                } catch (queueError: Exception) {
                                                    status = queueError.message ?: "Could not safely persist the signed message."
                                                }
                                            } else {
                                                status = error.message ?: "Could not send this Hive message."
                                            }
                                        } finally {
                                            busy = false
                                        }
                                    }
                                },
                                enabled = !busy && recipientNodeId.isNotBlank() && messageBody.isNotBlank(),
                                modifier = Modifier.fillMaxWidth(),
                            ) { Text("SIGN & SEND MESSAGE") }
                            OutlinedButton(
                                onClick = {
                                    checkIn(
                                        store, client, scope,
                                        { busy = it }, { role = it }, { status = it },
                                        { page ->
                                            inboxMessages = page.messages
                                            inboxNextCursor = page.nextCursor
                                        },
                                        { signingPublicKey = it },
                                        { queuedMessageCount = it },
                                    )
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
                                    inboxMessages = emptyList()
                                    inboxNextCursor = null
                                    queuedMessageCount = 0
                                    signingPublicKey = ""
                                    role = "Not connected"
                                    status = "This Android device's saved Hive credentials were cleared."
                                },
                                enabled = !busy,
                                modifier = Modifier.fillMaxWidth(),
                            ) {
                                Text("CLEAR CREDENTIALS & UNSENT MESSAGES")
                            }
                        }
                        Spacer(Modifier.height(4.dp))
                        Text("NODE ROLE", style = MaterialTheme.typography.labelMedium)
                        Text(role, style = MaterialTheme.typography.headlineSmall, color = MaterialTheme.colorScheme.primary)
                        Text(status, style = MaterialTheme.typography.bodyMedium)
                        if (queuedMessageCount > 0) {
                            Text(
                                "ENCRYPTED OUTBOX • $queuedMessageCount message(s) waiting to retry",
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.primary,
                            )
                        }
                        if (signingPublicKey.isNotBlank()) {
                            Text("DEVICE ED25519 PUBLIC KEY", style = MaterialTheme.typography.labelMedium)
                            SelectionContainer {
                                Text(
                                    signingPublicKey,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.8f),
                                )
                            }
                            Text(
                                "The server registry must contain this exact public key. The private signing key remains encrypted with Android Keystore.",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.72f),
                            )
                        }
                        if (inboxMessages.isNotEmpty()) {
                            Text(
                                "HIVE INBOX • ${inboxMessages.size} LOADED",
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.primary,
                            )
                            inboxMessages.forEach { message ->
                                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                    Text(
                                        message.envelope.optString("message_id"),
                                        style = MaterialTheme.typography.bodySmall,
                                        fontWeight = FontWeight.SemiBold,
                                    )
                                    Text(
                                        "From: ${message.envelope.optString("sender_node_id", "Unknown node")} • ${message.envelope.optString("scope", "message")}",
                                        style = MaterialTheme.typography.bodySmall,
                                    )
                                    Text("Status: ${message.status}", style = MaterialTheme.typography.labelSmall)
                                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        OutlinedButton(
                                            onClick = {
                                                scope.launch {
                                                    busy = true
                                                    try {
                                                        val credentials = store.load()
                                                            ?: throw IllegalStateException("No saved Hive credentials.")
                                                        val acknowledgement = mapOf(
                                                            "ack_id" to java.util.UUID.randomUUID().toString().lowercase(),
                                                            "message_id" to message.envelope.getString("message_id"),
                                                            "node_id" to credentials.nodeId,
                                                            "status" to "processed",
                                                            "created_at" to java.time.Instant.now().toString(),
                                                        )
                                                        val signed = store.signAcknowledgement(acknowledgement)
                                                        val response = client.acknowledge(credentials, signed)
                                                        inboxMessages = inboxMessages.filterNot {
                                                            it.envelope.optString("message_id") == response.messageId
                                                        }
                                                        status = "Message ${response.messageId} acknowledged as ${response.status}."
                                                    } catch (error: Exception) {
                                                        status = error.message ?: "Could not acknowledge this message."
                                                    } finally {
                                                        busy = false
                                                    }
                                                }
                                            },
                                            enabled = !busy,
                                        ) { Text("PROCESSED") }
                                        OutlinedButton(
                                            onClick = {
                                                scope.launch {
                                                    busy = true
                                                    try {
                                                        val credentials = store.load()
                                                            ?: throw IllegalStateException("No saved Hive credentials.")
                                                        val acknowledgement = mapOf(
                                                            "ack_id" to java.util.UUID.randomUUID().toString().lowercase(),
                                                            "message_id" to message.envelope.getString("message_id"),
                                                            "node_id" to credentials.nodeId,
                                                            "status" to "rejected",
                                                            "created_at" to java.time.Instant.now().toString(),
                                                        )
                                                        val signed = store.signAcknowledgement(acknowledgement)
                                                        val response = client.acknowledge(credentials, signed)
                                                        inboxMessages = inboxMessages.filterNot {
                                                            it.envelope.optString("message_id") == response.messageId
                                                        }
                                                        status = "Message ${response.messageId} rejected and acknowledged."
                                                    } catch (error: Exception) {
                                                        status = error.message ?: "Could not reject this message."
                                                    } finally {
                                                        busy = false
                                                    }
                                                }
                                            },
                                            enabled = !busy,
                                        ) { Text("REJECT") }
                                    }
                                }
                            }
                        }
                        if (inboxNextCursor != null && hasSavedCredentials) {
                            OutlinedButton(
                                onClick = {
                                    scope.launch {
                                        busy = true
                                        try {
                                            val credentials = store.load()
                                                ?: throw IllegalStateException("No saved Hive credentials.")
                                            val page = client.inbox(credentials, cursor = inboxNextCursor)
                                            inboxMessages = inboxMessages + page.messages
                                            inboxNextCursor = page.nextCursor
                                        } catch (error: Exception) {
                                            status = error.message ?: "Could not load the next inbox page."
                                        } finally {
                                            busy = false
                                        }
                                    }
                                },
                                enabled = !busy,
                                modifier = Modifier.fillMaxWidth(),
                            ) {
                                Text("LOAD MORE MESSAGES")
                            }
                        }
                        if (busy) {
                            Text("Contacting Hive…", color = MaterialTheme.colorScheme.primary)
                        }
                        Text(
                            "The backend assigns this device's role. This Android app cannot grant itself admin access. Its bearer token is encrypted with Android Keystore and is not shared with the iPhone.",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.72f),
                        )
                    }
                }
            }
        }
    }

    private fun checkIn(
        store: HiveNodeCredentialStore,
        client: HiveNodeClient,
        scope: kotlinx.coroutines.CoroutineScope,
        setBusy: (Boolean) -> Unit,
        setRole: (String) -> Unit,
        setStatus: (String) -> Unit,
        setInbox: (HiveInboxResponse) -> Unit,
        setSigningPublicKey: (String) -> Unit,
        setQueuedCount: (Int) -> Unit,
    ) {
        scope.launch {
            setBusy(true)
            try {
                val credentials = store.load()
                    ?: throw IllegalStateException("No saved Hive credentials. Save the provisioned credentials first.")
                val response = client.heartbeat(credentials)
                for (queued in store.queuedSignedMessages()) {
                    try {
                        client.submitMessage(credentials, queued)
                        store.removeQueuedMessage(queued.getString("message_id"))
                    } catch (_: Exception) {
                        break
                    }
                }
                setQueuedCount(store.queuedSignedMessages().size)
                val inbox = client.inbox(credentials)
                val signingIdentity = store.loadOrCreateSigningIdentity()
                setRole(if (response.role == "primary_admin") "PRIMARY / ADMIN" else "SECONDARY")
                setInbox(inbox)
                setSigningPublicKey(signingIdentity.publicKeyBase64)
                setStatus("Heartbeat accepted • ${response.status} • ${inbox.messages.size} pending message(s)")
            } catch (error: Exception) {
                setStatus(error.message ?: "Hive heartbeat failed.")
            } finally {
                setBusy(false)
            }
        }
    }
}
