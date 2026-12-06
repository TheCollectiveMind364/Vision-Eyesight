package com.collective.vision.hive

import android.net.Uri
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

data class HiveHeartbeatResponse(
    val nodeId: String,
    val role: String,
    val status: String,
    val lastSeenAt: String,
)

data class HiveInboxMessage(
    val envelope: JSONObject,
    val status: String,
)

data class HiveInboxResponse(
    val nodeId: String,
    val messages: List<HiveInboxMessage>,
)
class HiveNodeClient(
    private val baseUrl: String = "https://collective-hive-staging.onrender.com",
) {
    suspend fun inbox(credentials: HiveNodeCredentials): HiveInboxResponse =
        withContext(Dispatchers.IO) {
            require(credentials.nodeId.isNotBlank()) { "Node ID is required." }
            require(credentials.bearerToken.isNotBlank()) { "Hive credentials are not configured." }
            val nodeId = Uri.encode(credentials.nodeId)
            val connection = (URL("$baseUrl/v1/nodes/$nodeId/inbox").openConnection() as HttpURLConnection)
            try {
                connection.requestMethod = "GET"
                connection.connectTimeout = 10_000
                connection.readTimeout = 10_000
                connection.setRequestProperty("Authorization", "Bearer ${credentials.bearerToken}")
                val code = connection.responseCode
                val stream = if (code in 200..299) connection.inputStream else connection.errorStream
                val body = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
                if (code !in 200..299) {
                    val detail = runCatching { JSONObject(body).optString("detail") }.getOrNull()
                        ?.takeIf { it.isNotBlank() } ?: "Request was rejected."
                    throw IllegalStateException("Hive request failed (HTTP $code): $detail")
                }
                val json = JSONObject(body)
                val responseNodeId = json.getString("node_id")
                require(responseNodeId == credentials.nodeId) { "Hive inbox node identity mismatch." }
                val messagesJson = json.getJSONArray("messages")
                val messages = (0 until messagesJson.length()).map { index ->
                    val item = messagesJson.getJSONObject(index)
                    HiveInboxMessage(
                        envelope = item.getJSONObject("envelope"),
                        status = item.getString("status"),
                    )
                }
                HiveInboxResponse(nodeId = responseNodeId, messages = messages)
            } finally {
                connection.disconnect()
            }
        }

    suspend fun heartbeat(credentials: HiveNodeCredentials): HiveHeartbeatResponse =
        withContext(Dispatchers.IO) {
            require(credentials.nodeId.isNotBlank()) { "Node ID is required." }
            require(credentials.bearerToken.isNotBlank()) { "Hive credentials are not configured." }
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
                    throw IllegalStateException("Hive request failed (HTTP $code): $detail")
                }
                val json = JSONObject(body)
                HiveHeartbeatResponse(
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
