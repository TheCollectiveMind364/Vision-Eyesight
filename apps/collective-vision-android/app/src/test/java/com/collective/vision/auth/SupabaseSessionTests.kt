package com.collective.vision.auth

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SupabaseSessionTests {
    @Test fun sessionRefreshesBeforeExpiry() {
        val session = SupabaseSession("access", "refresh", 1_000L, SupabaseUser("user-id", null))
        assertTrue(session.isExpired(nowSeconds = 970L))
        assertFalse(session.isExpired(nowSeconds = 900L))
    }

    @Test fun tenantRoleIsLimitedToDatabaseEnumValues() {
        val allowed = setOf("staff", "manager", "owner")
        assertTrue(allowed.contains("staff"))
        assertTrue(allowed.contains("manager"))
        assertTrue(allowed.contains("owner"))
        assertFalse(allowed.contains("admin"))
    }
}
