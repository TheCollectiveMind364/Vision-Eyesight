package com.collective.vision.auth

import android.content.Context

/**
 * Which business the signed-in person is working in (INV-12, issue #70).
 * One membership is chosen automatically; more than one requires an explicit choice.
 * A saved choice is honored only while it is still an active membership.
 * Mirrors ActiveBusinessResolution on iOS.
 */
sealed class ActiveBusinessResolution {
    object None : ActiveBusinessResolution()
    data class Selected(val membership: TenantMembership) : ActiveBusinessResolution()
    data class NeedsChoice(val choices: List<TenantMembership>) : ActiveBusinessResolution()

    companion object {
        fun resolve(memberships: List<TenantMembership>, savedTenantId: String?): ActiveBusinessResolution {
            val active = memberships.filter { it.active }
            if (active.isEmpty()) return None
            if (active.size == 1) return Selected(active[0])
            active.firstOrNull { it.tenantId.equals(savedTenantId, ignoreCase = true) }?.let { return Selected(it) }
            return NeedsChoice(active.sortedBy { it.displayName.lowercase() })
        }
    }
}

/**
 * Remembers the chosen business per user on this device. Not a secret and not an
 * authorization: the server re-checks membership on every request.
 */
class ActiveBusinessStore(context: Context) {
    private val prefs = context.getSharedPreferences("collective_active_business", Context.MODE_PRIVATE)
    fun load(userId: String): String? = prefs.getString(userId, null)
    fun save(userId: String, tenantId: String) { prefs.edit().putString(userId, tenantId).apply() }
    fun clear(userId: String) { prefs.edit().remove(userId).apply() }
}
