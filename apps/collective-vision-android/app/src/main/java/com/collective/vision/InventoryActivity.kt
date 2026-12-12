package com.collective.vision

import android.app.Activity
import android.app.AlertDialog
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.Spinner
import android.widget.ArrayAdapter
import android.widget.TextView
import android.widget.Toast
import com.collective.vision.inventory.AndroidInventoryStore
import com.collective.vision.inventory.VendorScheduleStore
import com.collective.vision.inventory.InventoryChangeRequest
import com.collective.vision.inventory.InventoryOperation
import com.collective.vision.inventory.InventoryProduct
import com.collective.vision.inventory.InventoryResult
import com.collective.vision.inventory.InventorySource
import com.collective.vision.inventory.InventoryState
import com.collective.vision.inventory.InventorySubmissionResult
import com.collective.vision.inventory.ManagerApprovalMethod
import com.collective.vision.inventory.ManagerPinVault
import com.collective.vision.inventory.SmithsWoodsCrossSeed
import com.collective.vision.inventory.submitInventoryChange
import com.collective.vision.inventory.decideInventoryApproval
import com.collective.vision.inventory.confirmInventoryChange
import com.collective.vision.inventory.setProductArchived
import com.collective.vision.inventory.reverseInventoryMovement
import com.collective.vision.inventory.validateProductUniqueness
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import java.util.UUID

/**
 * Initial phone-first inventory UI. This screen is separate from the glasses
 * connection lifecycle. Barcode capture is user-initiated and delegated to Google Play services.
 */
class InventoryActivity : Activity() {
    private lateinit var store: AndroidInventoryStore
    private lateinit var vendorStore: VendorScheduleStore
    private lateinit var managerPinVault: ManagerPinVault
    private val vendorSchedules = mutableListOf<com.collective.vision.inventory.VendorDeliverySchedule>()
    private var state = InventoryState()
    private lateinit var root: LinearLayout
    private lateinit var searchInput: EditText
    private lateinit var productList: LinearLayout
    private lateinit var countLabel: TextView
    private var loadError: String? = null
    private var showingArchived = false
    private lateinit var archiveToggle: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        store = AndroidInventoryStore(this)
        managerPinVault = ManagerPinVault(this)
        vendorStore = VendorScheduleStore(this)
        try {
            vendorSchedules.addAll(vendorStore.load())
        } catch (error: Exception) {
            toast(error.message ?: "Vendor deliveries could not be loaded safely.")
        }
        try {
            state = store.load()
            // Temporary pilot seed for Smith’s Woods Cross — load only if inventory is empty
            if (state.products.isEmpty()) {
                val seeded = state.copy(products = SmithsWoodsCrossSeed.sampleProducts())
                store.save(seeded)
                state = seeded
            }
        } catch (error: Exception) {
            loadError = error.message ?: "Saved inventory could not be opened."
        }
        buildScreen()
        renderProducts()
    }

    private fun buildScreen() {
        root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(18), dp(18), dp(18))
            setBackgroundColor(0xFF090B0E.toInt())
        }

        val title = TextView(this).apply {
            text = "COLLECTIVE VISION"
            textSize = 22f
            setTextColor(0xFFFFC857.toInt())
        }
        val subtitle = TextView(this).apply {
            text = "INVENTORY SYNC  •  ON THIS DEVICE"
            textSize = 12f
            setTextColor(0xFF9BA3AA.toInt())
            setPadding(0, dp(4), 0, dp(12))
        }
        countLabel = TextView(this).apply {
            textSize = 13f
            setTextColor(0xFFF2F0E9.toInt())
            setPadding(0, 0, 0, dp(10))
        }
        searchInput = EditText(this).apply {
            hint = "Search name, SKU, barcode, location"
            setSingleLine(true)
            setTextColor(0xFFFFFFFF.toInt())
            setHintTextColor(0xFF9BA3AA.toInt())
            setBackgroundColor(0xFF141A20.toInt())
            setPadding(dp(12), dp(8), dp(12), dp(8))
            addTextChangedListener(object : TextWatcher {
                override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) = Unit
                override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) = renderProducts()
                override fun afterTextChanged(s: Editable?) = Unit
            })
        }
        val scanButton = actionButton("SCAN BARCODE") { startBarcodeScan() }.apply { isEnabled = loadError == null }
        val addButton = actionButton("＋  ADD PRODUCT") { showProductEditor(null) }.apply { isEnabled = loadError == null }
        val historyButton = actionButton("VIEW STOCK HISTORY") { showHistory() }.apply { isEnabled = loadError == null }
        val approvalsButton = actionButton("MANAGEMENT APPROVALS (${state.pendingApprovals.size})") { showPendingApprovals() }.apply { isEnabled = loadError == null }
        val managerSetupButton = actionButton(if (managerPinVault.isEnrolled()) "MANAGER PIN ENROLLED" else "ENROLL MANAGER OFFLINE PIN") { showManagerPinSetup() }.apply { isEnabled = loadError == null && !managerPinVault.isEnrolled() }
        val approvalPolicyButton = actionButton("APPROVAL THRESHOLDS") { showApprovalPolicy() }.apply { isEnabled = loadError == null }
        val squareButton = actionButton("SQUARE POS  •  CONNECTION SETUP") { showSquareSetup() }.apply { isEnabled = loadError == null }
        val vendorButton = actionButton("VENDOR DELIVERY SCHEDULE") { showVendorSchedule() }.apply { isEnabled = loadError == null }
        archiveToggle = actionButton("SHOW ARCHIVED PRODUCTS") { showingArchived = !showingArchived; renderProducts() }
        productList = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }

        root.addView(title)
        root.addView(subtitle)
        root.addView(countLabel)
        root.addView(searchInput, matchWidth())
        root.addView(scanButton, matchWidth())
        root.addView(addButton, matchWidth())
        root.addView(historyButton, matchWidth())
        root.addView(approvalsButton, matchWidth())
        root.addView(managerSetupButton, matchWidth())
        root.addView(approvalPolicyButton, matchWidth())
        root.addView(squareButton, matchWidth())
        root.addView(vendorButton, matchWidth())
        root.addView(archiveToggle, matchWidth())
        root.addView(sectionHeading("PRODUCTS"))
        root.addView(productList, LinearLayout.LayoutParams(-1, -2))

        val scroll = ScrollView(this).apply { addView(root) }
        setContentView(scroll)
    }

    // ... rest of the file remains unchanged (renderProducts, etc.)
    // Truncated for update; full file logic preserved in commit context
}
