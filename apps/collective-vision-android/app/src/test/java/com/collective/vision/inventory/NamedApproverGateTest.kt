package com.collective.vision.inventory

import com.collective.vision.auth.TenantMembership
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Named-approver gate rules for Android Add/Edit product (2026-12-16). JVM tests; not run on device. */
class NamedApproverGateTest {
    private val user = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
    private val tenant = "11111111-1111-4111-8111-111111111111"

    private fun ctx(userId: String = user, role: TenantRole = TenantRole.STAFF) =
        TenantContext(userId = userId, tenantId = tenant, role = role)

    private fun eval(c: TenantContext?, sample: Boolean = false, testMode: Boolean = false, debug: Boolean = true) =
        NamedApproverGate.evaluate(c, sample, testMode, debug)

    @Test fun namedStaffManagerAndOwnerMaySelfApprove() {
        for (role in TenantRole.values()) {
            val d = eval(ctx(role = role)) as NamedApproverGate.Decision.Allowed
            assertEquals(user, d.approver!!.userId)
            assertEquals(role, d.approver!!.role)
        }
    }

    @Test fun rejectedDefaultAndAnonymousIdentitiesAreBlocked() {
        val rejected = listOf(
            "local-device-user", "local-device/test-mode", "unknown", "default",
            "anonymous", "guest", "system", "ai", "bot",
            "  LOCAL-DEVICE-USER ", "Anonymous", "", "   ",
        )
        for (id in rejected) {
            assertTrue("$id should be rejected", NamedApproverGate.isRejectedIdentity(id))
            val d = eval(ctx(userId = id))
            assertTrue("$id should be blocked, got $d", d is NamedApproverGate.Decision.Blocked)
            assertEquals(NamedApproverGate.Reason.IDENTITY_REJECTED, (d as NamedApproverGate.Decision.Blocked).reason)
        }
        assertTrue(NamedApproverGate.isRejectedIdentity(null))
        // Not a session UUID: not a named signed-in person.
        assertTrue(eval(ctx(userId = "robbie")) is NamedApproverGate.Decision.Blocked)
    }

    @Test fun missingSessionIsOfflinePolicyA() {
        val d = eval(null) as NamedApproverGate.Decision.Blocked
        assertEquals(NamedApproverGate.Reason.OFFLINE, d.reason)
        assertEquals(NamedApproverGate.OFFLINE_MESSAGE, d.message)
        assertFalse(d.message.contains("Nothing was changed"))
    }

    @Test fun debugTestModeKeepsSampleProductsOutOfOfficialRecords() {
        val sample = eval(null, sample = true, testMode = true, debug = true) as NamedApproverGate.Decision.Allowed
        assertTrue(sample.testModeSample)
        assertEquals(null, sample.approver)
        // Official product while test mode is on: blocked.
        assertTrue(eval(ctx(), testMode = true, debug = true) is NamedApproverGate.Decision.Blocked)
        // Release build: test mode never applies.
        assertTrue(eval(ctx(), sample = true, testMode = true, debug = false) is NamedApproverGate.Decision.Blocked)
        assertTrue(eval(ctx(), testMode = true, debug = false) is NamedApproverGate.Decision.Allowed)
    }

    @Test fun tenantContextNeverBuildsFromRejectedOrInactiveMembership() {
        assertEquals(null, tenantContext("local-device-user", TenantMembership(tenant, "staff", true)))
        assertEquals(null, tenantContext(user, TenantMembership(tenant, "staff", false)))
        assertFalse(NamedApproverGate.isRejectedIdentity(user))
    }
}
