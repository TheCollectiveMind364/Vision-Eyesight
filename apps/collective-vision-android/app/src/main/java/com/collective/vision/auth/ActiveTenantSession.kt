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

    /** Builds a context only from an active membership with a valid user and tenant id. */
    fun select(userId: String, membership: TenantMembership): TenantContext? {
        val context = tenantContext(userId, membership)
        current = context
        return context
    }

    fun clear() {
        current = null
    }

    fun context(): TenantContext? = current
}
