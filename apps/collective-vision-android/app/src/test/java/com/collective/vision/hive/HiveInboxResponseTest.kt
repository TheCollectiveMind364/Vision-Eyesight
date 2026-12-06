package com.collective.vision.hive

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Assert.assertFalse
import org.junit.Test
import java.util.Base64

class HiveInboxResponseTest {
    @Test
    fun parsesMessagesAndContinuationCursor() {
        val response = parseHiveInboxResponse(
            """
            {
              "node_id": "android-secondary",
              "messages": [
                {
                  "status": "received",
                  "envelope": {
                    "message_id": "message-1",
                    "payload": { "schema": "collective.message.v1", "data": { "body": "hello" } }
                  }
                }
              ],
              "next_cursor": "cursor-v1"
            }
            """.trimIndent(),
            "android-secondary",
        )

        assertEquals("android-secondary", response.nodeId)
        assertEquals(1, response.messages.size)
        assertEquals("received", response.messages.single().status)
        assertEquals("message-1", response.messages.single().envelope.optString("message_id"))
        assertEquals("cursor-v1", response.nextCursor)
    }

    @Test
    fun permitsEmptyInboxWithoutContinuationCursor() {
        val response = parseHiveInboxResponse(
            """{"node_id":"android-secondary","messages":[],"next_cursor":null}""",
            "android-secondary",
        )
        assertEquals(emptyList<HiveInboxMessage>(), response.messages)
        assertNull(response.nextCursor)
    }

    @Test
    fun Ed25519AcknowledgementMatchesSharedProtocolFixture() {
        val acknowledgement = mapOf(
            "ack_id" to "11111111-1111-4111-8111-111111111111",
            "message_id" to "22222222-2222-4222-8222-222222222222",
            "node_id" to "android-secondary",
            "status" to "processed",
            "created_at" to "2026-12-06T03:00:00+00:00",
        )
        val canonical = String(canonicalHiveAcknowledgement(acknowledgement), Charsets.UTF_8)
        assertEquals(
            """{"ack_id":"11111111-1111-4111-8111-111111111111","created_at":"2026-12-06T03:00:00+00:00","message_id":"22222222-2222-4222-8222-222222222222","node_id":"android-secondary","status":"processed"}""",
            canonical,
        )
        val seed = Base64.getDecoder().decode("AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=")
        val signed = signHiveAcknowledgement(seed, acknowledgement)
        assertEquals(
            "ATX1bShf/dQD/mrvcsVu/M+3GwbboynziYLs1PzEMSWX0N+6sX9OtgTk1OkZFq2D434WfgjWGLMZbrtT3rlpBw==",
            signed["signature"],
        )
        assertTrue(
            verifyHiveAcknowledgement(
                "A6EHv/POEL4dcN0Y50vAmWfk1jCbpQ1fHdyGZBJVMbg=",
                signed,
            ),
        )
        assertFalse(
            verifyHiveAcknowledgement(
                "A6EHv/POEL4dcN0Y50vAmWfk1jCbpQ1fHdyGZBJVMbg=",
                signed + ("status" to "rejected"),
            ),
        )
    }

    @Test
    fun retryClassifierQueuesOnlyTransientFailures() {
        assertTrue(isRetryableHiveFailure(java.io.IOException("network offline")))
        assertTrue(isRetryableHiveFailure(IllegalStateException("Hive request failed (HTTP 503): unavailable")))
        assertTrue(isRetryableHiveFailure(IllegalStateException("Hive request failed (HTTP 429): rate limited")))
        assertFalse(isRetryableHiveFailure(IllegalStateException("Hive request failed (HTTP 422): invalid signature")))
        assertFalse(isRetryableHiveFailure(IllegalStateException("Hive request failed (HTTP 401): invalid token")))
    }

    @Test
    fun canonicalMessagePayloadHashMatchesProtocolFixture() {
        val payload = org.json.JSONObject()
            .put("schema", "collective.message.text.v1")
            .put("data", org.json.JSONObject().put("body", "hello"))
        assertEquals(
            """{"data":{"body":"hello"},"schema":"collective.message.text.v1"}""",
            canonicalHiveJson(payload),
        )
        assertEquals(
            "5a238e9404c6309387140d4ebf7914dc129d77982dd46366c130baca6557805e",
            hivePayloadSha256(payload),
        )
    }

    @Test
    fun rejectsResponseForDifferentNode() {
        assertThrows(IllegalArgumentException::class.java) {
            parseHiveInboxResponse(
                """{"node_id":"other-node","messages":[],"next_cursor":null}""",
                "android-secondary",
            )
        }
    }
}
