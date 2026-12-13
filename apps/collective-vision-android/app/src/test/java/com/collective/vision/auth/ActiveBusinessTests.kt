package com.collective.vision.auth

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class ActiveBusinessTests {
    private fun m(name: String, id: String = name, active: Boolean = true) =
        TenantMembership(id, "staff", active, name)

    @Test fun noActiveMembershipsMeansNoBusiness() {
        assertEquals(ActiveBusinessResolution.None, ActiveBusinessResolution.resolve(emptyList(), null))
        assertEquals(ActiveBusinessResolution.None, ActiveBusinessResolution.resolve(listOf(m("A", active = false)), null))
    }

    @Test fun singleMembershipIsChosenAutomatically() {
        val a = m("A")
        assertEquals(ActiveBusinessResolution.Selected(a), ActiveBusinessResolution.resolve(listOf(a), null))
    }

    @Test fun severalMembershipsRequireAnExplicitChoice() {
        val a = m("A"); val b = m("B")
        assertEquals(ActiveBusinessResolution.NeedsChoice(listOf(a, b)), ActiveBusinessResolution.resolve(listOf(b, a), null))
    }

    @Test fun savedChoiceIsHonoredOnlyWhileStillAMember() {
        val a = m("A"); val b = m("B")
        assertEquals(ActiveBusinessResolution.Selected(b), ActiveBusinessResolution.resolve(listOf(a, b), "B"))
        assertEquals(ActiveBusinessResolution.NeedsChoice(listOf(a, b)), ActiveBusinessResolution.resolve(listOf(a, b), "gone"))
    }

    @Test fun membershipsAreFilteredToTheSignedInUser() {
        val path = SupabaseAuthClient.membershipsPath("DA9F5EBA-E31D-4F02-AE96-554D6AE373DA")
        assertTrue(path.contains("user_id=eq.da9f5eba-e31d-4f02-ae96-554d6ae373da"))
        assertTrue(path.contains("tenants(name)"))
        assertTrue(path.contains("active=eq.true"))
    }

    @Test fun fallbackNameAndRoleLabel() {
        val unnamed = TenantMembership("C0000000-0000", "owner", true, null)
        assertEquals("Business c0000000", unnamed.displayName)
        assertEquals("Owner", unnamed.roleLabel)
    }
}
