package com.collective.vision.auth

import com.collective.vision.inventory.TenantContext
import com.collective.vision.inventory.tenantContext

/**
 * The signed-in user id next to the selected business, held in memory for this
 * process only (issue #68). It mirrors iOS passing `sessionUserId` with
 * `activeBusiness` so the inventory screen can build a [TenantContext] without a
 * new server call.
 *
 * Nothing here is written to disk. Offline mode clears it, so catalog matching is
 * refused and manual search stays available. The server still re-checks
 * membership on every online request; this is not an authorization.
 */
object ActiveTenantSession {
    @Volatile
    private var current: TenantContext? = null

    /** Optional display name (account email) for the signed-in person, in memory only. Added 2026-12-16. */
    @Volatile
    private var currentDisplayName: String? = null

    /** Builds a context only from an active membership with a valid user and tenant id. */
    fun select(userId: String, membership: TenantMembership): TenantContext? = select(userId, membership, null)

    /** Same as [select], also keeping an optional display name for confirmation summaries. */
    fun select(userId: String, membership: TenantMembership, displayName: String?): TenantContext? {
        val context = tenantContext(userId, membership)
        current = context
        currentDisplayName = if (context == null) null else displayName?.trim()?.takeIf { it.isNotEmpty() }
        return context
    }

    fun clear() {
        current = null
        currentDisplayName = null
    }

    fun displayName(): String? = currentDisplayName

    fun context(): TenantContext? = current
}
