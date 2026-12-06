package com.collective.vision.hive

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Test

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
    fun rejectsResponseForDifferentNode() {
        assertThrows(IllegalArgumentException::class.java) {
            parseHiveInboxResponse(
                """{"node_id":"other-node","messages":[],"next_cursor":null}""",
                "android-secondary",
            )
        }
    }
}
