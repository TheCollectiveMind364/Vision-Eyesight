package com.collective.vision.inventory

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * Local-only persistence adapter. Writes a complete JSON snapshot atomically
 * through SharedPreferences; no network or account sync is performed.
 */
class AndroidInventoryStore(context: Context) : InventoryStore {
    private val preferences: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    override fun load(): InventoryState {
        val raw = preferences.getString(STATE_KEY, null) ?: return InventoryState()
        return try {
            decode(JSONObject(raw))
        } catch (error: Exception) {
            throw IllegalStateException("Saved inventory could not be read. Original data was left untouched.", error)
        }
    }

    override fun save(state: InventoryState) {
        val encoded = encode(state).toString()
        check(preferences.edit().putString(STATE_KEY, encoded).commit()) {
            "Inventory could not be saved to this device."
        }
    }

    private fun encode(state: InventoryState): JSONObject = JSONObject().apply {
        put("schemaVersion", SCHEMA_VERSION)
        put("products", JSONArray().apply {
            state.products.forEach { product ->
                put(JSONObject().apply {
                    put("id", product.id)
                    put("name", product.name)
                    put("sku", product.sku)
                    put("barcode", product.barcode ?: JSONObject.NULL)
                    put("location", product.location)
                    put("description", product.description ?: JSONObject.NULL)
                    put("onHand", product.onHand)
                    put("lowStockThreshold", product.lowStockThreshold ?: JSONObject.NULL)
                    put("isArchived", product.isArchived)
                    put("isSampleCatalog", product.isSampleCatalog)
                })
            }
        })
        put("pendingApprovals", JSONArray().apply {
            state.pendingApprovals.forEach { p -> put(JSONObject().apply {
                put("id", p.id)
                put("productId", p.request.productId)
                put("operation", p.request.operation.name)
                put("quantity", p.request.quantity)
                put("expectedCurrentQuantity", p.request.expectedCurrentQuantity)
                put("location", p.request.location)
                put("reason", p.request.reason)
                put("submittedBy", p.submittedBy)
                put("submittedAtEpochMillis", p.submittedAtEpochMillis)
            }) }
        })
        put("approvalPolicy", JSONObject().apply {
            put("absoluteThreshold", state.approvalPolicy.absoluteThreshold)
            put("percentThreshold", state.approvalPolicy.percentThreshold)
        })
        put("approvalHistory", JSONArray().apply {
            state.approvalHistory.forEach { a -> put(JSONObject().apply {
                put("id", a.id)
                put("requestId", a.requestId)
                put("productId", a.productId)
                put("submittedBy", a.submittedBy)
                put("decidedBy", a.decidedBy)
                put("method", a.method.name)
                put("approved", a.approved)
                put("decisionReason", a.decisionReason)
                put("previousQuantity", a.previousQuantity)
                put("requestedQuantity", a.requestedQuantity)
                put("decidedAtEpochMillis", a.decidedAtEpochMillis)
            }) }
        })
        // Additive (2026-12-16): written only when there are records, so older snapshots stay byte-compatible.
        if (state.productChangeAudit.isNotEmpty()) {
            put("productChangeAudit", JSONArray().apply {
                state.productChangeAudit.forEach { e -> put(JSONObject().apply {
                    put("id", e.id)
                    put("productId", e.productId)
                    put("action", e.action)
                    put("productName", e.productName)
                    put("sku", e.sku)
                    put("approverUserId", e.approverUserId)
                    put("approverRole", e.approverRole)
                    put("tenantId", e.tenantId)
                    put("selfApproved", e.selfApproved)
                    put("occurredAtEpochMillis", e.occurredAtEpochMillis)
                }) }
            })
        }
        put("movements", JSONArray().apply {
            state.movements.forEach { movement ->
                put(JSONObject().apply {
                    put("id", movement.id)
                    put("productId", movement.productId)
                    put("operation", movement.operation.name)
                    put("quantity", movement.quantity)
                    put("previousQuantity", movement.previousQuantity)
                    put("newQuantity", movement.newQuantity)
                    put("delta", movement.delta)
                    put("location", movement.location)
                    put("reason", movement.reason)
                    put("actorId", movement.actorId)
                    put("source", movement.source.name)
                    put("occurredAtEpochMillis", movement.occurredAtEpochMillis)
                    put("reversalOfMovementId", movement.reversalOfMovementId ?: JSONObject.NULL)
                })
            }
        })
    }

    private fun decode(json: JSONObject): InventoryState {
        // Never interpret a newer or unversioned snapshot as this schema: doing so
        // could silently discard fields written by a future app version.
        val storedVersion = json.optInt("schemaVersion", -1)
        require(storedVersion == SCHEMA_VERSION) {
            "Saved inventory uses schema version $storedVersion; this app supports version $SCHEMA_VERSION. Original data was left untouched."
        }
        val productsJson = json.optJSONArray("products")
            ?: throw IllegalStateException("Saved inventory is missing its products list.")
        val movementsJson = json.optJSONArray("movements")
            ?: throw IllegalStateException("Saved inventory is missing its movements list.")
        val products = buildList {
            for (index in 0 until productsJson.length()) {
                val item = productsJson.getJSONObject(index)
                add(
                    InventoryProduct(
                        id = item.getString("id"),
                        name = item.getString("name"),
                        sku = item.getString("sku"),
                        barcode = item.optionalString("barcode"),
                        location = item.getString("location"),
                        description = item.optionalString("description"),
                        onHand = item.getInt("onHand"),
                        lowStockThreshold = item.optionalInt("lowStockThreshold"),
                        isArchived = item.optBoolean("isArchived", false),
                        isSampleCatalog = item.optBoolean("isSampleCatalog", false),
                    ),
                )
            }
        }
        val movements = buildList {
            for (index in 0 until movementsJson.length()) {
                val item = movementsJson.getJSONObject(index)
                add(
                    InventoryMovement(
                        id = item.getString("id"),
                        productId = item.getString("productId"),
                        operation = InventoryOperation.valueOf(item.getString("operation")),
                        quantity = item.getInt("quantity"),
                        previousQuantity = item.getInt("previousQuantity"),
                        newQuantity = item.getInt("newQuantity"),
                        delta = item.getInt("delta"),
                        location = item.getString("location"),
                        reason = item.getString("reason"),
                        actorId = item.getString("actorId"),
                        source = InventorySource.valueOf(item.getString("source")),
                        occurredAtEpochMillis = item.getLong("occurredAtEpochMillis"),
                        reversalOfMovementId = item.optionalString("reversalOfMovementId"),
                    ),
                )
            }
        }
        val pendingApprovals = buildList {
            val items = json.optJSONArray("pendingApprovals") ?: JSONArray()
            for (i in 0 until items.length()) {
                val item = items.getJSONObject(i)
                val request = InventoryChangeRequest(
                    productId = item.getString("productId"),
                    operation = InventoryOperation.valueOf(item.getString("operation")),
                    quantity = item.getInt("quantity"),
                    expectedCurrentQuantity = item.getInt("expectedCurrentQuantity"),
                    location = item.getString("location"),
                    reason = item.getString("reason"),
                )
                val before = request.expectedCurrentQuantity
                val after = when (request.operation) {
                    InventoryOperation.SET_ON_HAND -> request.quantity
                    InventoryOperation.RECEIVE -> Math.addExact(before, request.quantity)
                    InventoryOperation.DEDUCT -> before - request.quantity
                }
                val preview = InventoryChangePreview(
                    productId = request.productId, operation = request.operation,
                    previousQuantity = before, newQuantity = after, delta = after - before,
                    location = request.location, reason = request.reason,
                )
                add(PendingInventoryApproval(
                    id = item.getString("id"), request = request, preview = preview,
                    submittedBy = item.getString("submittedBy"),
                    submittedAtEpochMillis = item.getLong("submittedAtEpochMillis"),
                ))
            }
        }
        val approvalHistory = buildList {
            val items = json.optJSONArray("approvalHistory") ?: JSONArray()
            for (i in 0 until items.length()) {
                val item = items.getJSONObject(i)
                add(InventoryApprovalRecord(
                    id = item.getString("id"), requestId = item.getString("requestId"),
                    productId = item.getString("productId"), submittedBy = item.getString("submittedBy"),
                    decidedBy = item.getString("decidedBy"),
                    method = ManagerApprovalMethod.valueOf(item.getString("method")),
                    approved = item.getBoolean("approved"), decisionReason = item.getString("decisionReason"),
                    previousQuantity = item.getInt("previousQuantity"),
                    requestedQuantity = item.getInt("requestedQuantity"),
                    decidedAtEpochMillis = item.getLong("decidedAtEpochMillis"),
                ))
            }
        }
        val policyJson = json.optJSONObject("approvalPolicy")
        val approvalPolicy = InventoryApprovalPolicy(
            absoluteThreshold = policyJson?.optInt("absoluteThreshold", 10) ?: 10,
            percentThreshold = policyJson?.optInt("percentThreshold", 20) ?: 20,
        )
        return InventoryState(
            products = products, movements = movements, pendingApprovals = pendingApprovals,
            approvalHistory = approvalHistory, approvalPolicy = approvalPolicy,
            productChangeAudit = buildList {
                val items = json.optJSONArray("productChangeAudit") ?: JSONArray()
                for (index in 0 until items.length()) {
                    val e = items.getJSONObject(index)
                    add(ProductChangeAuditEntry(
                        id = e.getString("id"),
                        productId = e.getString("productId"),
                        action = e.getString("action"),
                        productName = e.getString("productName"),
                        sku = e.getString("sku"),
                        approverUserId = e.getString("approverUserId"),
                        approverRole = e.getString("approverRole"),
                        tenantId = e.getString("tenantId"),
                        selfApproved = e.optBoolean("selfApproved", false),
                        occurredAtEpochMillis = e.getLong("occurredAtEpochMillis"),
                    ))
                }
            },
        )
    }

    private fun JSONObject.optionalString(key: String): String? =
        if (isNull(key) || !has(key)) null else getString(key)

    private fun JSONObject.optionalInt(key: String): Int? =
        if (isNull(key) || !has(key)) null else getInt(key)

    private companion object {
        const val PREFERENCES_NAME = "collective_inventory"
        const val STATE_KEY = "inventory_state"
        const val SCHEMA_VERSION = 1
    }
}
