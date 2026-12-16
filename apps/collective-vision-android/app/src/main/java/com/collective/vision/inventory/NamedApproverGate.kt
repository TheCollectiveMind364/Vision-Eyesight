package com.collective.vision.inventory

import java.util.UUID

/**
 * Named-approver gate for Android Add/Edit product, added 2026-12-16.
 * James decided (2026-12-16 12:50 PM PT, via Hive Coordinator) to build this gate before the
 * barcode lookup merges. Rules follow named-approval-fix-spec.md and the decisions of
 * 2026-12-14 10:13 PM, 11:20 PM and 11:41 PM PT (via Hive Coordinator):
 * - a signed-in named person is required; default, blank or anonymous identities don't count;
 * - a named person may approve their own change; no biometric or second sign-in step;
 * - offline policy A: no official save while offline.
 */
object NamedApproverGate {
    /** Rejected regardless of case and surrounding whitespace (spec 3.1). */
    val REJECTED_IDENTITIES = setOf(
        "local-device-user", "local-device/test-mode", "unknown", "default",
        "anonymous", "guest", "system", "ai", "bot",
    )

    /** Exact offline message (Privacy Guardian item 3, 2026-12-16). */
    const val OFFLINE_MESSAGE = "Offline: official changes are paused"
    const val IDENTITY_MESSAGE =
        "A signed-in named person must approve this change. This identity can't approve official product changes. " +
            "Nothing was changed."
    const val TENANT_CHANGED_MESSAGE =
        "The selected business changed before this change was confirmed. Nothing was changed. Start again in the correct business."
    const val TEST_MODE_OFFICIAL_MESSAGE =
        "Test mode is on. Official products can't be added or edited in test mode. Nothing was changed."

    sealed interface Decision {
        /** Allowed. [approver] is the named person; null only for debug test-mode sample products. */
        data class Allowed(val approver: NamedApprover?, val testModeSample: Boolean = false) : Decision
        data class Blocked(val reason: Reason, val message: String) : Decision
    }

    enum class Reason { OFFLINE, IDENTITY_REJECTED, TEST_MODE_OFFICIAL, ROLE_INSUFFICIENT }

    const val REVERSAL_ROLE_MESSAGE =
        "Only a manager or owner can reverse a stock movement. Ask a manager or owner to reverse this. Nothing was changed."
    const val MANAGER_ROLE_MESSAGE =
        "Only a manager or owner can make this change. Nothing was changed."

    data class NamedApprover(
        val userId: String,
        val tenantId: String,
        val role: TenantRole,
        /** Session display name when available; otherwise the summary falls back to the user id prefix. */
        val displayName: String? = null,
    ) {
        val roleLabel: String get() = role.name.lowercase().replaceFirstChar { it.uppercase() }
        /** Short label for the confirmation summary: session display name when available, else the user id prefix. */
        val shortLabel: String get() = displayName?.trim()?.takeIf { it.isNotEmpty() && !isRejectedIdentity(it) } ?: ("user " + userId.take(8))
    }

    /** True when [id] is blank or one of the rejected default/anonymous labels. */
    fun isRejectedIdentity(id: String?): Boolean {
        val normalized = id?.trim()?.lowercase().orEmpty()
        return normalized.isEmpty() || normalized in REJECTED_IDENTITIES
    }

    private fun isUuid(id: String): Boolean = try {
        UUID.fromString(id).toString().equals(id, ignoreCase = true)
    } catch (e: IllegalArgumentException) {
        false
    }

    /**
     * [context] is the signed-in business session (ActiveTenantSession). Offline mode clears it,
     * so a missing context is treated as offline (policy A).
     * Debug test-mode sample products stay outside the official gate and are never official records.
     */
    fun evaluate(
        context: TenantContext?,
        candidateIsSampleCatalog: Boolean,
        testModeOn: Boolean,
        debugBuild: Boolean,
        /** Validated internet (INTERNET + VALIDATED). Offline = no validated network OR no signed-in session. */
        networkValidated: Boolean = true,
        displayName: String? = null,
    ): Decision {
        if (candidateIsSampleCatalog) {
            return if (debugBuild && testModeOn) Decision.Allowed(null, testModeSample = true)
            else Decision.Blocked(Reason.TEST_MODE_OFFICIAL, TEST_MODE_OFFICIAL_MESSAGE)
        }
        if (testModeOn && debugBuild) {
            return Decision.Blocked(Reason.TEST_MODE_OFFICIAL, TEST_MODE_OFFICIAL_MESSAGE)
        }
        if (context == null || !networkValidated) return Decision.Blocked(Reason.OFFLINE, OFFLINE_MESSAGE)
        val userId = context.userId.trim()
        if (isRejectedIdentity(userId) || !isUuid(userId) || isRejectedIdentity(context.tenantId) || !isUuid(context.tenantId.trim())) {
            return Decision.Blocked(Reason.IDENTITY_REJECTED, IDENTITY_MESSAGE)
        }
        return Decision.Allowed(NamedApprover(userId.lowercase(), context.tenantId.trim().lowercase(), context.role, displayName))
    }

    /**
     * R9 re-check for every Confirm step: the confirming person must be the same named user in the
     * same business as the person who started the change.
     */
    fun sameApprover(started: NamedApprover, confirmed: NamedApprover?): Boolean =
        confirmed != null && confirmed.userId == started.userId && confirmed.tenantId == started.tenantId

    fun isManagerOrOwner(approver: NamedApprover): Boolean =
        approver.role == TenantRole.MANAGER || approver.role == TenantRole.OWNER

    /** Generic confirmation summary for stock movements, reversals, manager decisions and thresholds. */
    fun actionConfirmationSummary(approver: NamedApprover, action: String, details: List<String>): String = buildString {
        append("You are acting as ").append(approver.shortLabel).append(" (").append(approver.roleLabel).append(").\n")
        append("Approver: ").append(approver.shortLabel).append(" (").append(approver.roleLabel)
            .append("). You are approving your own change.\n\n")
        append(action)
        details.forEach { append('\n').append(it) }
        append("\nThis changes inventory on this device. Nothing is sent to Square.")
    }

    /** Audit entries for the active business only. With no active business, nothing is returned. */
    fun auditForTenant(entries: List<ProductChangeAuditEntry>, tenantId: String?): List<ProductChangeAuditEntry> {
        val tenant = tenantId?.trim()?.lowercase()?.takeIf { it.isNotEmpty() } ?: return emptyList()
        return entries.filter { it.tenantId.trim().lowercase() == tenant }
    }

    /** Export text of the audit list, filtered to the active business. */
    fun auditExportText(entries: List<ProductChangeAuditEntry>, tenantId: String?): String =
        auditForTenant(entries, tenantId).joinToString("\n") { e ->
            listOf(e.occurredAtEpochMillis.toString(), e.action, e.productName, e.sku, e.approverUserId, e.approverRole, e.tenantId,
                if (e.selfApproved) "self-approved" else "approved").joinToString(",")
        }

    /** Confirmation summary for archive/restore, shown before the named approver confirms. */
    fun archiveConfirmationSummary(approver: NamedApprover, archived: Boolean, product: InventoryProduct): String = buildString {
        append("You are acting as ").append(approver.shortLabel).append(" (").append(approver.roleLabel).append(").\n")
        append("Approver: ").append(approver.shortLabel).append(" (").append(approver.roleLabel)
            .append("). You are approving your own change.\n\n")
        append(if (archived) "Archive product: " else "Restore product: ").append(product.name).append('\n')
        append("SKU: ").append(product.sku).append('\n')
        append("Location: ").append(product.location).append('\n')
        append(if (archived) "The product is hidden from active inventory. Its quantity and stock history are kept."
            else "The product returns to active inventory with its saved quantity and history.")
        append("\nThis changes the product on this device. Nothing is sent to Square.")
    }

    /** Confirmation summary shown before the named approver confirms. */
    fun confirmationSummary(
        approver: NamedApprover,
        isNew: Boolean,
        candidate: InventoryProduct,
        existing: InventoryProduct?,
    ): String = buildString {
        append("You are acting as ").append(approver.shortLabel).append(" (").append(approver.roleLabel).append(").\n")
        append("Approver: ").append(approver.shortLabel).append(" (").append(approver.roleLabel)
            .append("). You are approving your own change.\n\n")
        append(if (isNew) "Add product" else "Edit product").append(": ").append(candidate.name).append('\n')
        append("SKU: ").append(candidate.sku).append('\n')
        append("Barcode: ").append(candidate.barcode ?: "none").append('\n')
        append("Location: ").append(candidate.location)
        if (existing != null) {
            append('\n').append("Previously: ").append(existing.name).append(" · ").append(existing.sku)
                .append(" · ").append(existing.location)
        }
        append("\nStock on hand is not changed by this save.")
        append("\nThis saves the product on this device. Nothing is sent to Square.")
    }
}

/** Append-only local record of a named-approver product add/edit. Additive; older snapshots load without it. */
data class ProductChangeAuditEntry(
    val id: String,
    val productId: String,
    val action: String,
    val productName: String,
    val sku: String,
    val approverUserId: String,
    val approverRole: String,
    val tenantId: String,
    val selfApproved: Boolean,
    val occurredAtEpochMillis: Long,
)
