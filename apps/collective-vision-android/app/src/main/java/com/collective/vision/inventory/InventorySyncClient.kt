package com.collective.vision.inventory

import android.net.Uri
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

data class InventorySyncHeartbeatResponse(
    val nodeId: String,
    val role: String,
    val status: String,
    val lastSeenAt: String,
)

class InventorySyncClient(
    private val baseUrl: String = "https://collective-hive-staging.onrender.com",
) {
    suspend fun heartbeat(credentials: InventorySyncCredentials): InventorySyncHeartbeatResponse =
        withContext(Dispatchers.IO) {
            require(credentials.nodeId.isNotBlank()) { "Node ID is required." }
            require(credentials.bearerToken.isNotBlank()) { "Inventory sync credentials are not configured." }
            val nodeId = Uri.encode(credentials.nodeId)
            val connection = (URL("$baseUrl/v1/nodes/$nodeId/heartbeat").openConnection() as HttpURLConnection)
            try {
                connection.requestMethod = "POST"
                connection.connectTimeout = 10_000
                connection.readTimeout = 10_000
                connection.setRequestProperty("Authorization", "Bearer ${credentials.bearerToken}")
                val code = connection.responseCode
                val stream = if (code in 200..299) connection.inputStream else connection.errorStream
                val body = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
                if (code !in 200..299) {
                    val detail = runCatching { JSONObject(body).optString("detail") }.getOrNull()
                        ?.takeIf { it.isNotBlank() } ?: "Request was rejected."
                    throw IllegalStateException("Inventory sync request failed (HTTP $code): $detail")
                }
                val json = JSONObject(body)
                InventorySyncHeartbeatResponse(
                    nodeId = json.getString("node_id"),
                    role = json.getString("role"),
                    status = json.getString("status"),
                    lastSeenAt = json.getString("last_seen_at"),
                )
            } finally {
                connection.disconnect()
            }
        }
}
