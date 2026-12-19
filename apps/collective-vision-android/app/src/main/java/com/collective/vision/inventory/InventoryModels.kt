/*
 * Collective Vision — platform-neutral inventory domain.
 * No Android UI, database, barcode SDK, or network dependency.
 */
package com.collective.vision.inventory

data class InventoryProduct(
    val id: String,
    val name: String,
    val sku: String,
    val barcode: String? = null,
    val location: String,
    val description: String? = null,
    val onHand: Int = 0,
    val lowStockThreshold: Int? = null,
    val isArchived: Boolean = false,
    /** Device-local sample catalog. Absent on older snapshots, which means a real product. */
    val isSampleCatalog: Boolean = false,
) {
    init {
        require(id.isNotBlank()) { "Product ID is required." }
        require(name.isNotBlank()) { "Product name is required." }
        require(sku.isNotBlank()) { "SKU is required." }
        require(location.isNotBlank()) { "Location is required." }
        require(onHand >= 0) { "On-hand quantity cannot be negative." }
        require(lowStockThreshold == null || lowStockThreshold >= 0) {
            "Low-stock threshold cannot be negative."
        }
    }
}

/** Archive hides a product from active stock work without deleting its audit history. */
fun setProductArchived(
    state: InventoryState,
    productId: String,
    archived: Boolean,
): Result<InventoryState> = runCatching {
    check(state.products.any { it.id == productId }) { "Product was not found." }
    state.copy(products = state.products.map { product ->
        if (product.id == productId) product.copy(isArchived = archived) else product
    })
}

enum class InventoryOperation { SET_ON_HAND, RECEIVE, DEDUCT }
enum class InventorySource { MANUAL, BARCODE, IMPORT, GLASSES, INTEGRATION, TEST_SEED }

/**
 * Sample-catalog rows stay on the device. Official counts, export, and Square
 * catalog matching use the list this returns.
 */
fun productsEligibleForOfficialInventory(products: List<InventoryProduct>): List<InventoryProduct> =
    products.filterNot { it.isSampleCatalog }

const val SAMPLE_CATALOG_EXCLUDED_REASON =
    "Sample catalog items stay on this device. They are excluded from official counts, export, and Square catalog matching."

data class InventoryChangeRequest(
    val productId: String,
    val operation: InventoryOperation,
    val quantity: Int,
    val expectedCurrentQuantity: Int,
    val location: String,
    val reason: String,
) {
    init {
        require(productId.isNotBlank()) { "Product ID is required." }
        require(quantity >= 0) { "Quantity cannot be negative." }
        require(expectedCurrentQuantity >= 0) { "Expected quantity cannot be negative." }
        require(location.isNotBlank()) { "Location is required." }
        require(reason.isNotBlank()) { "A reason is required for the stock change." }
        if (operation != InventoryOperation.SET_ON_HAND) {
            require(quantity > 0) { "Receive and deduct quantities must be greater than zero." }
        }
    }
}

data class InventoryChangePreview(
    val productId: String,
    val operation: InventoryOperation,
    val previousQuantity: Int,
    val newQuantity: Int,
    val delta: Int,
    val location: String,
    val reason: String,
)

data class InventoryMovement(
    val id: String,
    val productId: String,
    val operation: InventoryOperation,
    val quantity: Int,
    val previousQuantity: Int,
    val newQuantity: Int,
    val delta: Int,
    val location: String,
    val reason: String,
    val actorId: String,
    val source: InventorySource,
    val occurredAtEpochMillis: Long,
    /** Original movement ID when this append-only record reverses an earlier movement. */
    val reversalOfMovementId: String? = null,
) {
    init {
        require(id.isNotBlank()) { "Movement ID is required." }
        require(actorId.isNotBlank()) { "Actor ID is required." }
        require(occurredAtEpochMillis >= 0) { "Movement timestamp cannot be negative." }
    }
}

data class InventoryState(
    val products: List<InventoryProduct> = emptyList(),
    val movements: List<InventoryMovement> = emptyList(),
    val pendingApprovals: List<PendingInventoryApproval> = emptyList(),
    val approvalHistory: List<InventoryApprovalRecord> = emptyList(),
    val approvalPolicy: InventoryApprovalPolicy = InventoryApprovalPolicy(),
    /** Named-approver product add/edit records (2026-12-16). Additive; defaults to empty for older snapshots. */
    val productChangeAudit: List<ProductChangeAuditEntry> = emptyList(),
)

sealed interface InventoryResult {
    data class Success(val state: InventoryState, val movement: InventoryMovement) : InventoryResult
    data class Rejected(val reason: String) : InventoryResult
}

fun validateProductUniqueness(
    products: List<InventoryProduct>,
    candidate: InventoryProduct,
): String? {
    val normalizedSku = candidate.sku.trim().lowercase()
    val normalizedBarcode = candidate.barcode?.trim()?.takeIf { it.isNotEmpty() }

    if (products.any { it.id != candidate.id && it.sku.trim().lowercase() == normalizedSku }) {
        return "Another product already uses this SKU."
    }
    if (normalizedBarcode != null && products.any {
            it.id != candidate.id && it.barcode?.trim()?.equals(normalizedBarcode, ignoreCase = true) == true
        }) {
        return "Another product already uses this barcode."
    }
    return null
}

/** Return a reviewable preview; this function never changes stock. */
fun previewInventoryChange(
    state: InventoryState,
    request: InventoryChangeRequest,
): Result<InventoryChangePreview> = runCatching {
    val product = state.products.firstOrNull { it.id == request.productId }
        ?: error("Product was not found.")
    check(!product.isSampleCatalog) { SAMPLE_CATALOG_EXCLUDED_REASON }
    check(product.location == request.location) { "The selected location does not match the product location." }
    check(product.onHand == request.expectedCurrentQuantity) {
        "Stock changed since this review was prepared. Refresh and try again."
    }

    val newQuantity = when (request.operation) {
        InventoryOperation.SET_ON_HAND -> request.quantity
        InventoryOperation.RECEIVE -> Math.addExact(product.onHand, request.quantity)
        InventoryOperation.DEDUCT -> {
            check(request.quantity <= product.onHand) {
                "Cannot deduct more than the available on-hand quantity."
            }
            product.onHand - request.quantity
        }
    }
    InventoryChangePreview(
        productId = product.id,
        operation = request.operation,
        previousQuantity = product.onHand,
        newQuantity = newQuantity,
        delta = newQuantity - product.onHand,
        location = request.location,
        reason = request.reason.trim(),
    )
}

/** Commit only after explicit confirmation; movement ID is an idempotency key. */
fun confirmInventoryChange(
    state: InventoryState,
    request: InventoryChangeRequest,
    confirmed: Boolean,
    movementId: String,
    actorId: String,
    source: InventorySource,
    occurredAtEpochMillis: Long,
): InventoryResult {
    if (!confirmed) return InventoryResult.Rejected("Stock change was not confirmed.")
    if (state.products.any { it.id == request.productId && it.isSampleCatalog }) {
        return InventoryResult.Rejected(SAMPLE_CATALOG_EXCLUDED_REASON)
    }
    if (movementId.isBlank()) return InventoryResult.Rejected("Movement ID is required.")
    if (actorId.isBlank()) return InventoryResult.Rejected("Actor ID is required.")
    if (state.movements.any { it.id == movementId }) {
        return InventoryResult.Rejected("This stock change was already recorded.")
    }
    val preview = previewInventoryChange(state, request).getOrElse {
        return InventoryResult.Rejected(it.message ?: "Stock change could not be validated.")
    }
    val updatedProducts = state.products.map { product ->
        if (product.id == preview.productId) product.copy(onHand = preview.newQuantity) else product
    }
    val movement = InventoryMovement(
        id = movementId,
        productId = preview.productId,
        operation = preview.operation,
        quantity = request.quantity,
        previousQuantity = preview.previousQuantity,
        newQuantity = preview.newQuantity,
        delta = preview.delta,
        location = preview.location,
        reason = preview.reason,
        actorId = actorId,
        source = source,
        occurredAtEpochMillis = occurredAtEpochMillis,
    )
    return InventoryResult.Success(
        state.copy(products = updatedProducts, movements = state.movements + movement),
        movement,
    )
}

/**
 * Appends a compensating movement instead of editing or deleting history.
 * A movement can be reversed once, and only while its resulting quantity is
 * still the product's current quantity. Later movements must be corrected
 * separately so the audit trail remains chronological and explainable.
 */
fun reverseInventoryMovement(
    state: InventoryState,
    movementId: String,
    confirmed: Boolean,
    reversalMovementId: String,
    actorId: String,
    reason: String,
    occurredAtEpochMillis: Long,
): InventoryResult {
    if (!confirmed) return InventoryResult.Rejected("Reversal was not confirmed.")
    if (movementId.isBlank() || reversalMovementId.isBlank()) {
        return InventoryResult.Rejected("Movement IDs are required.")
    }
    if (actorId.isBlank()) return InventoryResult.Rejected("Actor ID is required.")
    if (reason.isBlank()) return InventoryResult.Rejected("A reason is required for the reversal.")
    if (occurredAtEpochMillis < 0) return InventoryResult.Rejected("Reversal timestamp is invalid.")
    if (state.movements.any { it.id == reversalMovementId }) {
        return InventoryResult.Rejected("This reversal was already recorded.")
    }
    val original = state.movements.firstOrNull { it.id == movementId }
        ?: return InventoryResult.Rejected("Original stock movement was not found.")
    if (original.reversalOfMovementId != null ||
        state.movements.any { it.reversalOfMovementId == original.id }) {
        return InventoryResult.Rejected("This movement has already been reversed.")
    }
    if (original.delta == 0) return InventoryResult.Rejected("A zero-change movement cannot be reversed.")
    if (original.quantity < 0 || original.previousQuantity < 0 || original.newQuantity < 0 ||
        original.delta.toLong() != original.newQuantity.toLong() - original.previousQuantity.toLong() ||
        original.occurredAtEpochMillis < 0) {
        return InventoryResult.Rejected("The original movement is malformed and cannot be reversed safely.")
    }
    val product = state.products.firstOrNull { it.id == original.productId }
        ?: return InventoryResult.Rejected("The original product was not found.")
    if (product.onHand != original.newQuantity) {
        return InventoryResult.Rejected(
            "This movement is no longer the latest stock change. Review later movements before correcting it."
        )
    }
    val reversedQuantity = try {
        Math.subtractExact(product.onHand, original.delta)
    } catch (_: ArithmeticException) {
        return InventoryResult.Rejected("The reversal quantity is outside the supported range.")
    }
    if (reversedQuantity < 0) {
        return InventoryResult.Rejected("The reversal would create negative stock.")
    }
    val reversal = InventoryMovement(
        id = reversalMovementId,
        productId = original.productId,
        operation = original.operation,
        quantity = kotlin.math.abs(original.delta),
        previousQuantity = product.onHand,
        newQuantity = reversedQuantity,
        delta = -original.delta,
        location = original.location,
        reason = "REVERSAL of ${original.id}: ${reason.trim()}",
        actorId = actorId,
        source = InventorySource.MANUAL,
        occurredAtEpochMillis = occurredAtEpochMillis,
        reversalOfMovementId = original.id,
    )
    return InventoryResult.Success(
        state.copy(
            products = state.products.map {
                if (it.id == product.id) it.copy(onHand = reversedQuantity) else it
            },
            movements = state.movements + reversal,
        ),
        reversal,
    )
}


enum class ManagerApprovalMethod { ACCOUNT, OFFLINE_PIN }

data class InventoryApprovalPolicy(val absoluteThreshold: Int = 10, val percentThreshold: Int = 20) {
    init { require(absoluteThreshold > 0); require(percentThreshold in 1..1000) }
    fun requiresApproval(before: Int, after: Int): Boolean {
        val delta = kotlin.math.abs(after.toLong() - before.toLong())
        return delta > 0L && (delta >= absoluteThreshold || delta * 100.0 / maxOf(before, 1) >= percentThreshold)
    }
}

data class PendingInventoryApproval(
    val id: String, val request: InventoryChangeRequest, val preview: InventoryChangePreview,
    val submittedBy: String, val submittedAtEpochMillis: Long,
)

data class InventoryApprovalRecord(
    val id: String, val requestId: String, val productId: String,
    val submittedBy: String, val decidedBy: String, val method: ManagerApprovalMethod,
    val approved: Boolean, val decisionReason: String,
    val previousQuantity: Int, val requestedQuantity: Int, val decidedAtEpochMillis: Long,
)

sealed interface InventorySubmissionResult {
    data class Applied(val state: InventoryState, val movement: InventoryMovement) : InventorySubmissionResult
    data class Pending(val state: InventoryState, val approval: PendingInventoryApproval) : InventorySubmissionResult
    data class Rejected(val reason: String) : InventorySubmissionResult
}

fun submitInventoryChange(
    state: InventoryState, request: InventoryChangeRequest, confirmed: Boolean,
    approvalId: String, movementId: String, actorId: String, source: InventorySource,
    occurredAtEpochMillis: Long, policy: InventoryApprovalPolicy = state.approvalPolicy,
): InventorySubmissionResult {
    if (!confirmed) return InventorySubmissionResult.Rejected("Stock change was not confirmed.")
    if (state.products.any { it.id == request.productId && it.isSampleCatalog }) {
        return InventorySubmissionResult.Rejected(SAMPLE_CATALOG_EXCLUDED_REASON)
    }
    val preview = previewInventoryChange(state, request).getOrElse {
        return InventorySubmissionResult.Rejected(it.message ?: "Could not validate stock change.")
    }
    if (!policy.requiresApproval(preview.previousQuantity, preview.newQuantity)) {
        return when (val result = confirmInventoryChange(state, request, true, movementId, actorId, source, occurredAtEpochMillis)) {
            is InventoryResult.Success -> InventorySubmissionResult.Applied(result.state, result.movement)
            is InventoryResult.Rejected -> InventorySubmissionResult.Rejected(result.reason)
        }
    }
    if (approvalId.isBlank() || state.pendingApprovals.any { it.id == approvalId })
        return InventorySubmissionResult.Rejected("Approval request ID is missing or already used.")
    val pending = PendingInventoryApproval(approvalId, request, preview, actorId, occurredAtEpochMillis)
    return InventorySubmissionResult.Pending(state.copy(pendingApprovals = state.pendingApprovals + pending), pending)
}

fun decideInventoryApproval(
    state: InventoryState, requestId: String, managerId: String, method: ManagerApprovalMethod,
    approved: Boolean, reason: String, movementId: String, decidedAtEpochMillis: Long,
): InventorySubmissionResult {
    if (managerId.isBlank()) return InventorySubmissionResult.Rejected("Verified manager identity is required.")
    if (reason.isBlank()) return InventorySubmissionResult.Rejected("A decision reason is required.")
    val pending = state.pendingApprovals.firstOrNull { it.id == requestId }
        ?: return InventorySubmissionResult.Rejected("Pending approval was not found.")
    if (state.products.any { it.id == pending.request.productId && it.isSampleCatalog }) {
        return InventorySubmissionResult.Rejected(SAMPLE_CATALOG_EXCLUDED_REASON)
    }
    val record = InventoryApprovalRecord(
        id = java.util.UUID.randomUUID().toString(), requestId = requestId,
        productId = pending.preview.productId, submittedBy = pending.submittedBy,
        decidedBy = managerId, method = method, approved = approved, decisionReason = reason.trim(),
        previousQuantity = pending.preview.previousQuantity, requestedQuantity = pending.preview.newQuantity,
        decidedAtEpochMillis = decidedAtEpochMillis,
    )
    val remaining = state.copy(
        pendingApprovals = state.pendingApprovals.filterNot { it.id == requestId },
        approvalHistory = state.approvalHistory + record,
    )
    if (!approved) {
        val rejectionMovement = InventoryMovement(
            id = "rejected-" + record.id, productId = pending.preview.productId,
            operation = pending.preview.operation, quantity = 0,
            previousQuantity = pending.preview.previousQuantity, newQuantity = pending.preview.previousQuantity,
            delta = 0, location = pending.preview.location,
            reason = "Approval rejected by " + managerId + ": " + reason.trim(),
            actorId = managerId, source = InventorySource.MANUAL, occurredAtEpochMillis = decidedAtEpochMillis,
        )
        return InventorySubmissionResult.Applied(
            remaining.copy(movements = remaining.movements + rejectionMovement), rejectionMovement,
        )
    }
    val product = state.products.firstOrNull { it.id == pending.request.productId }
        ?: return InventorySubmissionResult.Rejected("Product no longer exists.")
    if (product.onHand != pending.preview.previousQuantity)
        return InventorySubmissionResult.Rejected("Inventory changed while approval was pending. Submit a fresh count.")
    return when (val result = confirmInventoryChange(remaining, pending.request, true, movementId, managerId, InventorySource.MANUAL, decidedAtEpochMillis)) {
        is InventoryResult.Success -> InventorySubmissionResult.Applied(result.state, result.movement)
        is InventoryResult.Rejected -> InventorySubmissionResult.Rejected(result.reason)
    }
}
/** Persistence contract; a durable Android implementation is a separate adapter. */
interface InventoryStore {
    fun load(): InventoryState
    fun save(state: InventoryState)
}
