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
                })
            }
        })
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
        return InventoryState(products = products, movements = movements)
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
