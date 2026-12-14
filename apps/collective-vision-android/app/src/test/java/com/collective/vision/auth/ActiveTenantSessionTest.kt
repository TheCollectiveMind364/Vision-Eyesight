package com.collective.vision.auth

import com.collective.vision.inventory.TenantRole
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ActiveTenantSessionTest {
    private val user = "33333333-3333-4333-8333-333333333333"
    private val tenant = "11111111-1111-4111-8111-111111111111"

    @After
    fun reset() = ActiveTenantSession.clear()

    @Test
    fun activeMembershipBuildsALowercaseContext() {
        val context = ActiveTenantSession.select(user.uppercase(), TenantMembership(tenant.uppercase(), "Manager", true))

        assertEquals(tenant, context?.tenantId)
        assertEquals(user, context?.userId)
        assertEquals(TenantRole.MANAGER, context?.role)
        assertEquals(context, ActiveTenantSession.context())
    }

    @Test
    fun inactiveMembershipOrUnknownRoleLeavesNoContext() {
        ActiveTenantSession.select(user, TenantMembership(tenant, "staff", true))
        ActiveTenantSession.select(user, TenantMembership(tenant, "staff", false))
        assertNull(ActiveTenantSession.context())

        ActiveTenantSession.select(user, TenantMembership(tenant, "auditor", true))
        assertNull(ActiveTenantSession.context())
    }

    @Test
    fun offlineClearsTheContext() {
        ActiveTenantSession.select(user, TenantMembership(tenant, "owner", true))
        ActiveTenantSession.clear()
        assertNull(ActiveTenantSession.context())
    }
}
