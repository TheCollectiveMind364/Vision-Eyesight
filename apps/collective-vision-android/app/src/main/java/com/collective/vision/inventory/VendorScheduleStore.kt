package com.collective.vision.inventory

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/** Local persistence for vendor delivery plans. Links and notes remain on-device. */
class VendorScheduleStore(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("collective_vendor_deliveries", Context.MODE_PRIVATE)

    fun load(): List<VendorDeliverySchedule> {
        val raw = prefs.getString(KEY, null) ?: return emptyList()
        return try {
            val root = JSONObject(raw)
            require(root.getInt("schemaVersion") == SCHEMA_VERSION) {
                "Vendor schedule data uses an unsupported version. Original data was left untouched."
            }
            val rows = root.getJSONArray("deliveries")
            buildList {
                for (i in 0 until rows.length()) {
                    val row = rows.getJSONObject(i)
                    add(VendorDeliverySchedule(
                        id = row.getString("id"),
                        vendorName = row.getString("vendorName"),
                        deliveryDateEpochMillis = row.getLong("deliveryDateEpochMillis"),
                        deliveryWindow = row.optNullableString("deliveryWindow"),
                        referenceNumber = row.optNullableString("referenceNumber"),
                        notes = row.optNullableString("notes"),
                        trackingUrl = row.optNullableString("trackingUrl"),
                        vendorUrl = row.optNullableString("vendorUrl"),
                    ))
                }
            }
        } catch (error: Exception) {
            throw IllegalStateException("Saved vendor deliveries could not be read. Original data was left untouched.", error)
        }
    }

    fun save(deliveries: List<VendorDeliverySchedule>) {
        val json = JSONObject().apply {
            put("schemaVersion", SCHEMA_VERSION)
            put("deliveries", JSONArray().apply {
                deliveries.forEach { delivery ->
                    put(JSONObject().apply {
                        put("id", delivery.id)
                        put("vendorName", delivery.vendorName)
                        put("deliveryDateEpochMillis", delivery.deliveryDateEpochMillis)
                        put("deliveryWindow", delivery.deliveryWindow ?: JSONObject.NULL)
                        put("referenceNumber", delivery.referenceNumber ?: JSONObject.NULL)
                        put("notes", delivery.notes ?: JSONObject.NULL)
                        put("trackingUrl", delivery.trackingUrl ?: JSONObject.NULL)
                        put("vendorUrl", delivery.vendorUrl ?: JSONObject.NULL)
                    })
                }
            })
        }
        check(prefs.edit().putString(KEY, json.toString()).commit()) {
            "Vendor delivery schedule could not be saved on this device."
        }
    }

    private fun JSONObject.optNullableString(key: String): String? =
        if (!has(key) || isNull(key)) null else getString(key)

    private companion object {
        const val KEY = "vendor_deliveries_v1"
        const val SCHEMA_VERSION = 1
    }
}
