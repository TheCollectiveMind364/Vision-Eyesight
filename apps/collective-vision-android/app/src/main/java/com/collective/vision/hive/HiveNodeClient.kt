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
    val nextCursor: String?,
)

data class HiveAcknowledgementResponse(
    val ackId: String,
    val messageId: String,
    val status: String,
    val duplicate: Boolean,
)

data class HiveMessageSubmitResponse(
    val messageId: String,
    val status: String,
    val duplicate: Boolean,
)
internal fun parseHiveInboxResponse(body: String, expectedNodeId: String): HiveInboxResponse {
    val json = JSONObject(body)
    val responseNodeId = json.getString("node_id")
    require(responseNodeId == expectedNodeId) { "Hive inbox node identity mismatch." }
    val messagesJson = json.getJSONArray("messages")
    val messages = (0 until messagesJson.length()).map { index ->
        val item = messagesJson.getJSONObject(index)
        HiveInboxMessage(
            envelope = item.getJSONObject("envelope"),
            status = item.getString("status"),
        )
    }
    return HiveInboxResponse(
        nodeId = responseNodeId,
        messages = messages,
        nextCursor = json.optString("next_cursor").takeIf { it.isNotBlank() && it != "null" },
    )
}

class HiveNodeClient(
    private val baseUrl: String = "https://collective-hive-staging.onrender.com",
) {
    suspend fun inbox(
        credentials: HiveNodeCredentials,
        limit: Int = 50,
        cursor: String? = null,
    ): HiveInboxResponse =
        withContext(Dispatchers.IO) {
            require(credentials.nodeId.isNotBlank()) { "Node ID is required." }
            require(credentials.bearerToken.isNotBlank()) { "Hive credentials are not configured." }
            require(limit in 1..100) { "Inbox page size must be between 1 and 100." }
            val nodeId = Uri.encode(credentials.nodeId)
            val cursorQuery = cursor?.let { "&cursor=${Uri.encode(it)}" }.orEmpty()
            val connection = (URL("$baseUrl/v1/nodes/$nodeId/inbox?limit=$limit$cursorQuery").openConnection() as HttpURLConnection)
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
                parseHiveInboxResponse(body, credentials.nodeId)
            } finally {
                connection.disconnect()
            }
        }

    suspend fun submitMessage(
        credentials: HiveNodeCredentials,
        envelope: JSONObject,
    ): HiveMessageSubmitResponse = withContext(Dispatchers.IO) {
        require(credentials.nodeId.isNotBlank()) { "Node ID is required." }
        require(credentials.bearerToken.isNotBlank()) { "Hive credentials are not configured." }
        require(envelope.optString("sender_node_id") == credentials.nodeId) {
            "Signed message sender does not match this device."
        }
        val connection = (URL("$baseUrl/v1/messages").openConnection() as HttpURLConnection)
        try {
            connection.requestMethod = "POST"
            connection.connectTimeout = 10_000
            connection.readTimeout = 10_000
            connection.doOutput = true
            connection.setRequestProperty("Authorization", "Bearer ${credentials.bearerToken}")
            connection.setRequestProperty("Content-Type", "application/json")
            val body = JSONObject().put("envelope", envelope).toString()
            connection.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
            val code = connection.responseCode
            val stream = if (code in 200..299) connection.inputStream else connection.errorStream
            val responseBody = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
            if (code !in 200..299) {
                val detail = runCatching { JSONObject(responseBody).optString("detail") }.getOrNull()
                    ?.takeIf { it.isNotBlank() } ?: "Request was rejected."
                throw IllegalStateException("Hive message submission failed (HTTP $code): $detail")
            }
            val json = JSONObject(responseBody)
            HiveMessageSubmitResponse(
                messageId = json.getString("message_id"),
                status = json.getString("status"),
                duplicate = json.optString("duplicate") == "true",
            )
        } finally {
            connection.disconnect()
        }
    }

    suspend fun acknowledge(
        credentials: HiveNodeCredentials,
        acknowledgement: JSONObject,
    ): HiveAcknowledgementResponse = withContext(Dispatchers.IO) {
        require(credentials.nodeId.isNotBlank()) { "Node ID is required." }
        require(credentials.bearerToken.isNotBlank()) { "Hive credentials are not configured." }
        val nodeId = Uri.encode(credentials.nodeId)
        val connection = (URL("$baseUrl/v1/nodes/$nodeId/acks").openConnection() as HttpURLConnection)
        try {
            connection.requestMethod = "POST"
            connection.connectTimeout = 10_000
            connection.readTimeout = 10_000
            connection.doOutput = true
            connection.setRequestProperty("Authorization", "Bearer ${credentials.bearerToken}")
            connection.setRequestProperty("Content-Type", "application/json")
            val body = JSONObject().put("envelope", acknowledgement).toString()
            connection.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
            val code = connection.responseCode
            val stream = if (code in 200..299) connection.inputStream else connection.errorStream
            val responseBody = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
            if (code !in 200..299) {
                val detail = runCatching { JSONObject(responseBody).optString("detail") }.getOrNull()
                    ?.takeIf { it.isNotBlank() } ?: "Request was rejected."
                throw IllegalStateException("Hive acknowledgement failed (HTTP $code): $detail")
            }
            val json = JSONObject(responseBody)
            HiveAcknowledgementResponse(
                ackId = json.getString("ack_id"),
                messageId = json.getString("message_id"),
                status = json.getString("status"),
                duplicate = json.optString("duplicate") == "true",
            )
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
