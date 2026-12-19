package com.collective.vision

import android.app.Activity
import android.app.AlertDialog
import android.content.Intent
import android.graphics.ImageDecoder
import android.net.Uri
import com.collective.vision.camera.DeviceFramePrivacy
import com.collective.vision.camera.FaceBlurCopy
import com.collective.vision.camera.FrameOrientation
import com.collective.vision.camera.FrameRelease
import com.collective.vision.camera.FrameSource
import kotlin.concurrent.thread
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.CheckBox
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.Spinner
import android.widget.ArrayAdapter
import android.widget.TextView
import android.widget.Toast
import com.collective.vision.auth.ActiveTenantSession
import com.collective.vision.inventory.AndroidInventoryStore
import com.collective.vision.inventory.NamedApproverGate
import com.collective.vision.inventory.ProductChangeAuditEntry
import com.collective.vision.inventory.BarcodeSymbologyNormalizer
import com.collective.vision.inventory.FileTenantBoundCatalog
import com.collective.vision.inventory.IdentificationMethod
import com.collective.vision.inventory.IdentificationPick
import com.collective.vision.inventory.IdentificationReviewModel
import com.collective.vision.inventory.IdentificationTextLine
import com.collective.vision.inventory.RootedTenantInventoryBytes
import com.collective.vision.inventory.ProductLabelTextRecognizer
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
import com.collective.vision.inventory.InventoryTestModeStore
import com.collective.vision.inventory.HttpUrlConnectionLookupTransport
import com.collective.vision.inventory.OffProductSuggestion
import com.collective.vision.inventory.OpenFoodFactsConfig
import com.collective.vision.inventory.ProductLookupCopy
import com.collective.vision.inventory.ProductLookupOutcome
import com.collective.vision.inventory.UnknownBarcodeLookup
import com.collective.vision.inventory.SAMPLE_CATALOG_EXCLUDED_REASON
import com.collective.vision.inventory.TEST_SEED_ACTOR_ID
import com.collective.vision.inventory.TestModeToggleResult
import com.collective.vision.inventory.decideTestCatalogSeed
import com.collective.vision.inventory.decideTestModeToggle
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
    private lateinit var testModeStore: InventoryTestModeStore
    private val vendorSchedules = mutableListOf<com.collective.vision.inventory.VendorDeliverySchedule>()
    private var state = InventoryState()
    private lateinit var root: LinearLayout
    private lateinit var searchInput: EditText
    private lateinit var productList: LinearLayout
    private lateinit var countLabel: TextView
    private var loadError: String? = null
    private var showingArchived = false
    private lateinit var archiveToggle: Button
    private lateinit var testModeButton: Button
    private lateinit var testModeBanner: TextView
    private lateinit var reviewModel: IdentificationReviewModel
    private lateinit var reviewPanel: LinearLayout

    // Unknown-barcode lookup (Open Food Facts), added 2026-12-16. Suggestions only.
    /** Test-only transport override; always null in the running app. */
    internal var lookupTransportForTests: com.collective.vision.inventory.ProductLookupTransport? = null
    /** Test-only network override; null uses the real validated-connectivity check. */
    internal var networkStatusForTests: com.collective.vision.inventory.NetworkStatus? = null
    private val networkStatus: com.collective.vision.inventory.NetworkStatus by lazy {
        networkStatusForTests ?: com.collective.vision.inventory.AndroidValidatedNetworkStatus(this)
    }
    private val productLookup by lazy {
        UnknownBarcodeLookup(
            // Tests replace the transport so no real request leaves the test JVM.
            transport = lookupTransportForTests ?: HttpUrlConnectionLookupTransport(),
            userAgent = OpenFoodFactsConfig.userAgent(BuildConfig.VERSION_NAME, BuildConfig.OFF_CONTACT),
        )
    }
    private var lookupGeneration = 0
    private var lookupCode: String? = null
    private var lookupPending = false
    private var lookupOutcome: ProductLookupOutcome? = null
    private val lookupPrefs by lazy { getSharedPreferences("product_lookup", MODE_PRIVATE) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        thread(name = "face-blur-canary", isDaemon = true) {
            DeviceFramePrivacy.gate.warm()
        }
        store = AndroidInventoryStore(this)
        // Issue #68: matching reads only Shops/business-<uuid>/collective-inventory.json under filesDir.
        reviewModel = IdentificationReviewModel(FileTenantBoundCatalog(RootedTenantInventoryBytes(filesDir)))
        managerPinVault = ManagerPinVault(this)
        vendorStore = VendorScheduleStore(this)
        testModeStore = InventoryTestModeStore(this)
        try {
            vendorSchedules.addAll(vendorStore.load())
        } catch (error: Exception) {
            toast(error.message ?: "Vendor deliveries could not be loaded safely.")
        }
        try {
            state = store.load()
            // Sample catalog is written only when test mode is explicitly on and
            // the saved product list is empty. Existing products stay in place.
            val decision = decideTestCatalogSeed(
                state,
                testModeStore.isEnabled() && BuildConfig.DEBUG,
                seedOccurredAtEpochMillis = System.currentTimeMillis(),
            )
            if (decision.persist) {
                store.save(decision.state)
            }
            state = decision.state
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
        testModeBanner = TextView(this).apply {
            text = "TEST MODE — sample catalog can fill an empty inventory, including META-TEST items. Products already saved stay on this device."
            textSize = 12f
            setTextColor(0xFFFFC857.toInt())
            setPadding(0, 0, 0, dp(10))
            visibility = View.GONE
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
        val scanNote = caption(FaceBlurCopy.BARCODE_SCANNER_CAPTION)
        val labelButton = actionButton("READ PRODUCT LABEL") { pickLabelImage() }.apply { isEnabled = loadError == null }
        val labelNote = caption(FaceBlurCopy.LABEL_PHOTO_CAPTION)
        val aimNote = caption(FaceBlurCopy.AIM_AT_PRODUCTS).apply {
            setTextColor(0xFFFFC247.toInt())
            setTypeface(typeface, android.graphics.Typeface.BOLD)
        }
        val addButton = actionButton("＋  ADD PRODUCT") { showProductEditor(null) }.apply { isEnabled = loadError == null }
        val historyButton = actionButton("VIEW STOCK HISTORY") { showHistory() }.apply { isEnabled = loadError == null }
        val approvalsButton = actionButton("MANAGEMENT APPROVALS (${state.pendingApprovals.size})") { showPendingApprovals() }.apply { isEnabled = loadError == null }
        val managerSetupButton = actionButton(if (managerPinVault.isEnrolled()) "MANAGER PIN ENROLLED" else "ENROLL MANAGER OFFLINE PIN") { showManagerPinSetup() }.apply { isEnabled = loadError == null && !managerPinVault.isEnrolled() }
        val approvalPolicyButton = actionButton("APPROVAL THRESHOLDS") { showApprovalPolicy() }.apply { isEnabled = loadError == null }
        val squareButton = actionButton("SQUARE POS  •  CONNECTION SETUP") { showSquareSetup() }.apply { isEnabled = loadError == null }
        val vendorButton = actionButton("VENDOR DELIVERY SCHEDULE") { showVendorSchedule() }.apply { isEnabled = loadError == null }
        archiveToggle = actionButton("SHOW ARCHIVED PRODUCTS") { showingArchived = !showingArchived; renderProducts() }
        testModeButton = actionButton("TEST MODE OFF — SAMPLE CATALOG") { showTestCatalogMode() }.apply {
            isEnabled = loadError == null
        }
        // Test mode is debug-only (James, 2026-12-14 11:41 PM PT, via Hive Coordinator). Applied 2026-12-16.
        if (!BuildConfig.DEBUG) testModeButton.visibility = View.GONE
        productList = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        reviewPanel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(0xFF141A20.toInt())
            setPadding(dp(12), dp(10), dp(12), dp(10))
            visibility = View.GONE
        }

        root.addView(title)
        root.addView(subtitle)
        root.addView(testModeBanner)
        root.addView(countLabel)
        root.addView(searchInput, matchWidth())
        root.addView(scanButton, matchWidth())
        root.addView(scanNote, matchWidth())
        // Settings toggle for the online lookup. Default ON. Added 2026-12-16.
        root.addView(CheckBox(this).apply {
            text = ProductLookupCopy.TOGGLE_LABEL
            setTextColor(0xFFF2F0E9.toInt())
            isChecked = lookupPrefs.getBoolean(KEY_LOOKUP_ENABLED, true)
            setOnCheckedChangeListener { _, checked ->
                lookupPrefs.edit().putBoolean(KEY_LOOKUP_ENABLED, checked).apply()
                if (!checked) clearLookupSuggestion()
                renderReview()
            }
        }, matchWidth())
        root.addView(labelButton, matchWidth())
        root.addView(aimNote, matchWidth())
        root.addView(labelNote, matchWidth())
        root.addView(reviewPanel, matchWidth())
        root.addView(addButton, matchWidth())
        root.addView(historyButton, matchWidth())
        root.addView(approvalsButton, matchWidth())
        root.addView(managerSetupButton, matchWidth())
        root.addView(approvalPolicyButton, matchWidth())
        root.addView(squareButton, matchWidth())
        root.addView(vendorButton, matchWidth())
        root.addView(testModeButton, matchWidth())
        root.addView(archiveToggle, matchWidth())
        root.addView(sectionHeading("PRODUCTS"))
        root.addView(productList, LinearLayout.LayoutParams(-1, -2))

        val scroll = ScrollView(this).apply { addView(root) }
        setContentView(scroll)
    }

    private fun renderProducts() {
        if (!::productList.isInitialized) return
        if (::testModeButton.isInitialized) {
            val testModeOn = testModeStore.isEnabled()
            testModeButton.text = if (testModeOn) {
                "TEST MODE ON — SAMPLE CATALOG"
            } else {
                "TEST MODE OFF — SAMPLE CATALOG"
            }
            testModeBanner.visibility = if (testModeOn) View.VISIBLE else View.GONE
        }
        productList.removeAllViews()
        val query = searchInput.text.toString().trim().lowercase()
        val visible = state.products.filter { product ->
            product.isArchived == showingArchived &&
            listOf(product.name, product.sku, product.barcode.orEmpty(), product.location, product.description.orEmpty())
                .any { it.lowercase().contains(query) }
        }.sortedBy { it.name.lowercase() }

        val lowStock = state.products.count { product ->
            !product.isArchived && product.lowStockThreshold?.let { product.onHand <= it } == true
        }
        val activeCount = state.products.count { !it.isArchived }
        val archivedCount = state.products.count { it.isArchived }
        countLabel.text = "$activeCount active  •  $archivedCount archived  •  ${state.movements.size} movements  •  $lowStock low stock  •  ${state.pendingApprovals.size} awaiting approval"
        archiveToggle.text = if (showingArchived) "SHOW ACTIVE PRODUCTS" else "SHOW ARCHIVED PRODUCTS"

        loadError?.let {
            productList.addView(messageCard("Inventory could not be loaded safely: $it"))
            return
        }
        if (visible.isEmpty()) {
            productList.addView(messageCard(if (query.isEmpty()) "No products yet. Add your first item." else "No products match that search."))
            return
        }
        visible.forEach { product ->
            val card = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(dp(12), dp(10), dp(12), dp(10))
                setBackgroundColor(0xFF101419.toInt())
            }
            val name = TextView(this).apply {
                text = product.name
                textSize = 17f
                setTextColor(0xFFFFFFFF.toInt())
            }
            val sampleLabel = if (product.isSampleCatalog) {
                TextView(this).apply {
                    text = "SAMPLE CATALOG — on this device only"
                    textSize = 12f
                    setTextColor(0xFFFFC857.toInt())
                }
            } else {
                null
            }
            val detail = TextView(this).apply {
                text = "SKU ${product.sku}  •  ${product.location}" +
                    (product.barcode?.let { "  •  $it" } ?: "")
                textSize = 12f
                setTextColor(0xFF9BA3AA.toInt())
            }
            val quantity = TextView(this).apply {
                text = "ON HAND: ${product.onHand}" +
                    (product.lowStockThreshold?.let { "  •  LOW STOCK AT $it" } ?: "")
                textSize = 14f
                setTextColor(if (product.lowStockThreshold != null && product.onHand <= product.lowStockThreshold) 0xFFFFC857.toInt() else 0xFF9EE0B1.toInt())
                setPadding(0, dp(6), 0, dp(2))
            }
            val actions = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            if (product.isArchived) {
                actions.addView(actionButton("RESTORE") { confirmArchiveChange(product, false) }, LinearLayout.LayoutParams(-1, dp(44)))
            } else {
                actions.addView(actionButton("STOCK") { showStockEditor(product) }, LinearLayout.LayoutParams(0, dp(44), 1f))
                actions.addView(actionButton("EDIT") { showProductEditor(product) }, LinearLayout.LayoutParams(0, dp(44), 1f))
                actions.addView(actionButton("ARCHIVE") { confirmArchiveChange(product, true) }, LinearLayout.LayoutParams(0, dp(44), 1f))
            }
            card.addView(name)
            sampleLabel?.let(card::addView)
            card.addView(detail)
            if (!product.description.isNullOrBlank()) {
                card.addView(TextView(this).apply {
                    text = product.description
                    textSize = 13f
                    setTextColor(0xFFD4DED7.toInt())
                })
            }
            card.addView(quantity)
            card.addView(actions)
            val params = LinearLayout.LayoutParams(-1, -2)
            params.bottomMargin = dp(10)
            productList.addView(card, params)
        }
    }

    private fun confirmArchiveChange(product: InventoryProduct, archived: Boolean) {
        val action = if (archived) "Archive" else "Restore"
        val explanation = if (archived) {
            "This hides the product from active inventory. Its quantity and stock history will be retained."
        } else {
            "This returns the product to active inventory with its saved quantity and history."
        }
        AlertDialog.Builder(this)
            .setTitle("$action ${product.name}?")
            .setMessage(explanation)
            .setNegativeButton("Cancel", null)
            .setPositiveButton(action) { _, _ ->
                // R8 (Privacy Guardian re-review, 2026-12-16): archive/restore goes through the named-approver gate.
                val decision = NamedApproverGate.evaluate(
                    context = ActiveTenantSession.context(),
                    candidateIsSampleCatalog = product.isSampleCatalog,
                    testModeOn = testModeStore.isEnabled(),
                    debugBuild = BuildConfig.DEBUG,
                    networkValidated = networkStatus.hasValidatedInternet(),
                    displayName = ActiveTenantSession.displayName(),
                )
                if (decision is NamedApproverGate.Decision.Blocked) {
                    showGateBlocked(decision.message)
                    return@setPositiveButton
                }
                val approver = (decision as NamedApproverGate.Decision.Allowed).approver
                if (approver == null) {
                    // Debug test-mode sample product: stays in the sample catalog, no official record.
                    applyArchiveChange(product, archived, approver = null)
                    return@setPositiveButton
                }
                AlertDialog.Builder(this)
                    .setTitle("Confirm product change")
                    .setMessage(NamedApproverGate.archiveConfirmationSummary(approver, archived, product))
                    .setNegativeButton("Back", null)
                    .setPositiveButton("Confirm and $action") { _, _ ->
                        // Re-check at confirm time: session, identity, and business (tenant) must be unchanged.
                        val again = NamedApproverGate.evaluate(
                            context = ActiveTenantSession.context(),
                            candidateIsSampleCatalog = product.isSampleCatalog,
                            testModeOn = testModeStore.isEnabled(),
                            debugBuild = BuildConfig.DEBUG,
                            networkValidated = networkStatus.hasValidatedInternet(),
                            displayName = ActiveTenantSession.displayName(),
                        )
                        val confirmed = (again as? NamedApproverGate.Decision.Allowed)?.approver
                        if (confirmed == null || confirmed.userId != approver.userId || confirmed.tenantId != approver.tenantId) {
                            val blockedMessage = (again as? NamedApproverGate.Decision.Blocked)?.message
                                ?: if (confirmed != null && confirmed.tenantId != approver.tenantId) NamedApproverGate.TENANT_CHANGED_MESSAGE
                                else NamedApproverGate.IDENTITY_MESSAGE
                            showGateBlocked(blockedMessage)
                            return@setPositiveButton
                        }
                        applyArchiveChange(product, archived, confirmed)
                    }
                    .show()
            }
            .show()
    }

    private fun applyArchiveChange(product: InventoryProduct, archived: Boolean, approver: NamedApproverGate.NamedApprover?) {
        val next = setProductArchived(state, product.id, archived).getOrElse {
            toast(it.message ?: "Could not update this product.")
            return
        }
        if (approver == null) {
            persist(next)
            return
        }
        val audit = ProductChangeAuditEntry(
            id = UUID.randomUUID().toString(),
            productId = product.id,
            action = if (archived) "archive" else "restore",
            productName = product.name,
            sku = product.sku,
            approverUserId = approver.userId,
            approverRole = approver.role.name.lowercase(),
            tenantId = approver.tenantId,
            selfApproved = true,
            occurredAtEpochMillis = System.currentTimeMillis(),
        )
        persist(next.copy(productChangeAudit = next.productChangeAudit + audit))
    }

    private fun showProductEditor(
        existing: InventoryProduct?,
        scannedBarcode: String? = null,
        suggestedName: String? = null,
        suggestedDescription: String? = null,
    ) {
        val form = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(8), dp(18), 0)
        }
        val name = field("Product name", existing?.name ?: suggestedName.orEmpty())
        val sku = field("SKU", existing?.sku.orEmpty())
        val barcode = field("Barcode (optional)", existing?.barcode ?: scannedBarcode.orEmpty())
        val location = field("Location", existing?.location ?: "Unassigned")
        val description = field("Description (optional)", existing?.description ?: suggestedDescription.orEmpty())
        val threshold = field("Low-stock threshold (optional)", existing?.lowStockThreshold?.toString().orEmpty())
        listOf(name, sku, barcode, location, description, threshold).forEach(form::addView)

        AlertDialog.Builder(this)
            .setTitle(if (existing == null) "Add product" else "Edit product")
            .setView(form)
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Save", null)
            .create().also { dialog ->
                dialog.setOnShowListener {
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener {
                        val candidate = try {
                            InventoryProduct(
                                id = existing?.id ?: UUID.randomUUID().toString(),
                                name = name.text.toString().trim(),
                                sku = sku.text.toString().trim(),
                                barcode = barcode.text.toString().trim().ifEmpty { null },
                                location = location.text.toString().trim(),
                                description = description.text.toString().trim().ifEmpty { null },
                                onHand = existing?.onHand ?: 0,
                                lowStockThreshold = threshold.text.toString().trim().ifEmpty { null }?.toInt(),
                                isSampleCatalog = existing?.isSampleCatalog ?: false,
                            )
                        } catch (error: Exception) {
                            toast(error.message ?: "Check the product details.")
                            return@setOnClickListener
                        }
                        val duplicate = validateProductUniqueness(state.products, candidate)
                        if (duplicate != null) {
                            toast(duplicate)
                            return@setOnClickListener
                        }
                        // Named-approver gate (2026-12-16): checked before any official product save.
                        val decision = NamedApproverGate.evaluate(
                            context = ActiveTenantSession.context(),
                            candidateIsSampleCatalog = candidate.isSampleCatalog,
                            testModeOn = testModeStore.isEnabled(),
                            debugBuild = BuildConfig.DEBUG,
                            networkValidated = networkStatus.hasValidatedInternet(),
                            displayName = ActiveTenantSession.displayName(),
                        )
                        if (decision is NamedApproverGate.Decision.Blocked) {
                            // Policy A and identity rules: explain and write nothing. The editor stays open.
                            showGateBlocked(decision.message)
                            return@setOnClickListener
                        }
                        val allowed = decision as NamedApproverGate.Decision.Allowed
                        val approver = allowed.approver
                        if (approver == null) {
                            // Debug test-mode sample product: stays in the sample catalog, no official record.
                            persist(productSaveState(existing, candidate))
                            dialog.dismiss()
                            return@setOnClickListener
                        }
                        AlertDialog.Builder(this@InventoryActivity)
                            .setTitle("Confirm product change")
                            .setMessage(NamedApproverGate.confirmationSummary(approver, existing == null, candidate, existing))
                            .setNegativeButton("Back", null)
                            .setPositiveButton("Confirm and save") { _, _ ->
                                // Re-check at confirm time: the session may have changed or gone offline.
                                val again = NamedApproverGate.evaluate(
                                    context = ActiveTenantSession.context(),
                                    candidateIsSampleCatalog = candidate.isSampleCatalog,
                                    testModeOn = testModeStore.isEnabled(),
                                    debugBuild = BuildConfig.DEBUG,
                                    networkValidated = networkStatus.hasValidatedInternet(),
                                    displayName = ActiveTenantSession.displayName(),
                                )
                                val confirmed = (again as? NamedApproverGate.Decision.Allowed)?.approver
                                // R9 (Privacy Guardian re-review, 2026-12-16): the business must also be unchanged.
                                if (confirmed == null || confirmed.userId != approver.userId || confirmed.tenantId != approver.tenantId) {
                                    val blockedMessage = (again as? NamedApproverGate.Decision.Blocked)?.message
                                        ?: if (confirmed != null && confirmed.tenantId != approver.tenantId) NamedApproverGate.TENANT_CHANGED_MESSAGE
                                        else NamedApproverGate.IDENTITY_MESSAGE
                                    showGateBlocked(blockedMessage)
                                    return@setPositiveButton
                                }
                                val audit = ProductChangeAuditEntry(
                                    id = UUID.randomUUID().toString(),
                                    productId = candidate.id,
                                    action = if (existing == null) "add" else "edit",
                                    productName = candidate.name,
                                    sku = candidate.sku,
                                    approverUserId = confirmed.userId,
                                    approverRole = confirmed.role.name.lowercase(),
                                    tenantId = confirmed.tenantId,
                                    selfApproved = true,
                                    occurredAtEpochMillis = System.currentTimeMillis(),
                                )
                                val next = productSaveState(existing, candidate).let {
                                    it.copy(productChangeAudit = it.productChangeAudit + audit)
                                }
                                persist(next)
                                dialog.dismiss()
                            }
                            .show()
                    }
                }
            }
            // dialog.show() added locally 2026-12-16 per Hive Coordinator's relay; flagged for James to veto before any push.
            .show()
    }

    private fun productSaveState(existing: InventoryProduct?, candidate: InventoryProduct): InventoryState =
        if (existing == null) {
            state.copy(products = state.products + candidate)
        } else {
            state.copy(products = state.products.map { if (it.id == candidate.id) candidate else it })
        }

    // ---- Named-approver helpers for official writes (Privacy Guardian items 3 and 4, 2026-12-16) ----

    private fun evaluateOfficialGate(candidateIsSampleCatalog: Boolean): NamedApproverGate.Decision =
        NamedApproverGate.evaluate(
            context = ActiveTenantSession.context(),
            candidateIsSampleCatalog = candidateIsSampleCatalog,
            testModeOn = testModeStore.isEnabled(),
            debugBuild = BuildConfig.DEBUG,
            networkValidated = networkStatus.hasValidatedInternet(),
            displayName = ActiveTenantSession.displayName(),
        )

    /**
     * Confirm-time re-check: gate again (session, identity, validated network) and require the same
     * user and the same business (R9). Shows the explanation and returns null when blocked.
     */
    private fun recheckOfficialGate(
        started: NamedApproverGate.NamedApprover,
        candidateIsSampleCatalog: Boolean,
        requireManagerOrOwner: Boolean = false,
        roleMessage: String = NamedApproverGate.MANAGER_ROLE_MESSAGE,
    ): NamedApproverGate.NamedApprover? {
        val again = evaluateOfficialGate(candidateIsSampleCatalog)
        val confirmed = (again as? NamedApproverGate.Decision.Allowed)?.approver
        if (!NamedApproverGate.sameApprover(started, confirmed)) {
            val message = (again as? NamedApproverGate.Decision.Blocked)?.message
                ?: if (confirmed != null && confirmed.tenantId != started.tenantId) NamedApproverGate.TENANT_CHANGED_MESSAGE
                else NamedApproverGate.IDENTITY_MESSAGE
            showGateBlocked(message)
            return null
        }
        if (requireManagerOrOwner && !NamedApproverGate.isManagerOrOwner(confirmed!!)) {
            showGateBlocked(roleMessage)
            return null
        }
        return confirmed
    }

    /** Starts the gate for an official action. Returns the named approver, or null after showing why it is blocked. */
    private fun startOfficialGate(
        candidateIsSampleCatalog: Boolean = false,
        requireManagerOrOwner: Boolean = false,
        roleMessage: String = NamedApproverGate.MANAGER_ROLE_MESSAGE,
    ): NamedApproverGate.NamedApprover? {
        val decision = evaluateOfficialGate(candidateIsSampleCatalog)
        if (decision is NamedApproverGate.Decision.Blocked) {
            showGateBlocked(decision.message)
            return null
        }
        val approver = (decision as NamedApproverGate.Decision.Allowed).approver
        if (approver == null) {
            showGateBlocked(NamedApproverGate.TEST_MODE_OFFICIAL_MESSAGE)
            return null
        }
        if (requireManagerOrOwner && !NamedApproverGate.isManagerOrOwner(approver)) {
            showGateBlocked(roleMessage)
            return null
        }
        return approver
    }

    private fun withAudit(
        next: InventoryState,
        approver: NamedApproverGate.NamedApprover,
        action: String,
        productId: String,
        productName: String,
        sku: String,
    ): InventoryState = next.copy(
        productChangeAudit = next.productChangeAudit + ProductChangeAuditEntry(
            id = UUID.randomUUID().toString(),
            productId = productId,
            action = action,
            productName = productName,
            sku = sku,
            approverUserId = approver.userId,
            approverRole = approver.role.name.lowercase(),
            tenantId = approver.tenantId,
            selfApproved = true,
            occurredAtEpochMillis = System.currentTimeMillis(),
        ),
    )

    private fun showGateBlocked(message: String) {
        AlertDialog.Builder(this)
            .setTitle("Product change not saved")
            .setMessage(message)
            .setPositiveButton("OK", null)
            .show()
    }

    private fun showStockEditor(product: InventoryProduct) {
        if (product.isSampleCatalog) {
            toast(SAMPLE_CATALOG_EXCLUDED_REASON)
            return
        }
        val form = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(8), dp(18), 0)
        }
        val operation = Spinner(this).apply {
            adapter = ArrayAdapter(
                this@InventoryActivity,
                android.R.layout.simple_spinner_dropdown_item,
                listOf("Set on hand", "Receive stock", "Deduct stock"),
            )
        }
        val quantity = field("Quantity", product.onHand.toString())
        val reason = field("Reason (required)", "")
        form.addView(TextView(this).apply {
            text = "Current stock: ${product.onHand}"
            setTextColor(0xFF202020.toInt())
        })
        form.addView(operation)
        form.addView(quantity)
        form.addView(reason)

        AlertDialog.Builder(this)
            .setTitle("Update ${product.name}")
            .setView(form)
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Review", null)
            .create().also { dialog ->
                dialog.setOnShowListener {
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener {
                        val qty = quantity.text.toString().trim().toIntOrNull()
                        if (qty == null || qty < 0) {
                            toast("Enter a valid non-negative quantity.")
                            return@setOnClickListener
                        }
                        val reasonText = reason.text.toString().trim()
                        if (reasonText.isEmpty()) {
                            toast("Enter a reason for this stock change.")
                            return@setOnClickListener
                        }
                        val selectedOperation = when (operation.selectedItemPosition) {
                            1 -> InventoryOperation.RECEIVE
                            2 -> InventoryOperation.DEDUCT
                            else -> InventoryOperation.SET_ON_HAND
                        }
                        val request = try {
                            InventoryChangeRequest(
                                productId = product.id,
                                operation = selectedOperation,
                                quantity = qty,
                                expectedCurrentQuantity = product.onHand,
                                location = product.location,
                                reason = reasonText,
                            )
                        } catch (error: Exception) {
                            toast(error.message ?: "Check the quantity.")
                            return@setOnClickListener
                        }
                        val preview = com.collective.vision.inventory.previewInventoryChange(state, request).getOrElse {
                            toast(it.message ?: "Could not review this change.")
                            return@setOnClickListener
                        }
                        // Named-approver gate for stock movements (Privacy Guardian item 4, 2026-12-16).
                        val decision = evaluateOfficialGate(candidateIsSampleCatalog = product.isSampleCatalog)
                        if (decision is NamedApproverGate.Decision.Blocked) {
                            showGateBlocked(decision.message)
                            return@setOnClickListener
                        }
                        val approver = (decision as NamedApproverGate.Decision.Allowed).approver
                        if (approver == null) {
                            showGateBlocked(NamedApproverGate.TEST_MODE_OFFICIAL_MESSAGE)
                            return@setOnClickListener
                        }
                        AlertDialog.Builder(this)
                            .setTitle("Confirm stock change")
                            .setMessage(
                                NamedApproverGate.actionConfirmationSummary(
                                    approver, "Stock change", listOf(
                                        "Operation: ${preview.operation}",
                                        "Product: ${product.name}",
                                        "Before: ${preview.previousQuantity}",
                                        "After: ${preview.newQuantity}",
                                        "Change: ${if (preview.delta >= 0) "+" else ""}${preview.delta}",
                                        "Reason: ${preview.reason}",
                                        "Scope: This changes stock on this device. Nothing is sent to Square.",
                                    ),
                                ).let { summary ->
                                    // Keep the original detail lines; the summary already lists them.
                                    summary
                                },
                            )
                            .setNegativeButton("Go back", null)
                            .setPositiveButton("Confirm") { _, _ ->
                                val confirmed = recheckOfficialGate(approver, product.isSampleCatalog) ?: return@setPositiveButton
                                val result = submitInventoryChange(
                                    state = state, request = request, confirmed = true,
                                    approvalId = UUID.randomUUID().toString(),
                                    movementId = UUID.randomUUID().toString(),
                                    actorId = confirmed.userId, source = InventorySource.MANUAL,
                                    occurredAtEpochMillis = System.currentTimeMillis(),
                                )
                                when (result) {
                                    is InventorySubmissionResult.Applied -> persist(withAudit(result.state, confirmed, "stock-change", product.id, product.name, product.sku))
                                    is InventorySubmissionResult.Pending -> {
                                        persist(withAudit(result.state, confirmed, "stock-change-pending", product.id, product.name, product.sku))
                                        toast("Significant count held for management approval. Official stock is unchanged.")
                                    }
                                    is InventorySubmissionResult.Rejected -> toast(result.reason)
                                }
                            }
                            .show()
                        dialog.dismiss()
                    }
                }
                // dialog.show() for the stock editor, added locally 2026-12-16: on main the "Update <product>" dialog was created but never shown, so stock changes could not be started. Same kind of fix as the Add/Edit dialog.show(); flagged for James to veto.
                dialog.show()
            }
    }


    private fun pickLabelImage() {
        val intent = Intent(Intent.ACTION_GET_CONTENT).apply { type = "image/*" }
        startActivityForResult(Intent.createChooser(intent, "Choose product label photo"), REQUEST_LABEL_IMAGE)
    }

    @Deprecated("Uses the platform image chooser for broad Android compatibility.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_LABEL_IMAGE && resultCode == RESULT_OK) {
            data?.data?.let(::recognizeLabelPhoto)
        }
    }

    private fun recognizeLabelPhoto(uri: Uri) {
        thread(name = "label-photo-face-gate") {
            val decoded = try {
                val source = ImageDecoder.createSource(contentResolver, uri)
                ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                    decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                    // Bound memory use for large photos before the face gate and OCR.
                    val maxDimension = 2048
                    val scale = minOf(
                        1f,
                        maxDimension.toFloat() / maxOf(info.size.width, info.size.height),
                    )
                    decoder.setTargetSize(
                        (info.size.width * scale).toInt().coerceAtLeast(1),
                        (info.size.height * scale).toInt().coerceAtLeast(1),
                    )
                }
            } catch (_: Exception) {
                null
            }
            if (decoded == null) {
                runOnUiThread {
                    if (!isFinishing) toast(FaceBlurCopy.LABEL_PHOTO_UNREADABLE)
                }
                return@thread
            }
            val width = decoded.width
            val height = decoded.height
            val raw = try {
                IntArray(width * height).also { decoded.getPixels(it, 0, width, 0, 0, width, height) }
            } catch (_: Exception) {
                null
            }
            decoded.recycle()
            if (raw == null) {
                runOnUiThread {
                    if (!isFinishing) toast(FaceBlurCopy.LABEL_PHOTO_WITHHELD)
                }
                return@thread
            }
            val decision = DeviceFramePrivacy.gate.release(
                raw,
                width,
                height,
                source = FrameSource.LABEL_PHOTO,
                rotationDegrees = FrameOrientation.labelPhotoDegrees(),
            )
            raw.fill(0)
            when (decision) {
                is FrameRelease.Released -> runOnUiThread {
                    if (isFinishing || isDestroyed) {
                        decision.frame.pixels.fill(0)
                        return@runOnUiThread
                    }
                    val recognizer = ProductLabelTextRecognizer()
                    recognizer.recognize(decision.frame)
                        .addOnSuccessListener { lines ->
                            recognizer.close()
                            val textLines = lines.map {
                                IdentificationTextLine(
                                    text = it.text,
                                    x = it.x.toDouble(),
                                    y = it.y.toDouble(),
                                    width = it.width.toDouble(),
                                    height = it.height.toDouble(),
                                )
                            }
                            reviewModel.acceptStillPhotoLabel(
                                textLines,
                                ocrFailed = false,
                                context = ActiveTenantSession.context(),
                            )
                            renderReview()
                        }
                        .addOnFailureListener {
                            recognizer.close()
                            reviewModel.acceptStillPhotoLabel(
                                null,
                                ocrFailed = true,
                                context = ActiveTenantSession.context(),
                            )
                            renderReview()
                        }
                }
                is FrameRelease.Withheld -> runOnUiThread {
                    if (!isFinishing) toast(FaceBlurCopy.LABEL_PHOTO_WITHHELD)
                }
            }
        }
    }

    /**
     * Google Code Scanner delegates camera access to Google Play services.
     * The app does not request CAMERA permission or receive image frames.
     */
    /**
     * Shows the scanner notice every time the scanner opens (named exception for the live
     * scanners: James, 2026-12-16 12:14 PM PT, via Hive Coordinator), then opens the
     * unchanged Play services scanner.
     */
    private fun startBarcodeScan() {
        AlertDialog.Builder(this)
            .setMessage(ProductLookupCopy.SCANNER_NOTICE)
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Scan") { _, _ -> launchBarcodeScanner() }
            .show()
    }

    private fun launchBarcodeScanner() {
        val options = GmsBarcodeScannerOptions.Builder()
            .setBarcodeFormats(
                Barcode.FORMAT_EAN_13,
                Barcode.FORMAT_EAN_8,
                Barcode.FORMAT_UPC_A,
                Barcode.FORMAT_UPC_E,
                Barcode.FORMAT_CODE_128,
                Barcode.FORMAT_CODE_39,
                Barcode.FORMAT_QR_CODE,
            )
            .enableAutoZoom()
            .build()

        GmsBarcodeScanning.getClient(this, options).startScan()
            .addOnSuccessListener { barcode ->
                val value = barcode.rawValue?.trim().orEmpty()
                if (value.isEmpty()) {
                    toast("The scanner returned an empty barcode.")
                    return@addOnSuccessListener
                }
                // Matching goes through the selected business's catalog only (issue #68).
                // The scanner returns a decoded value, not a frame, so label OCR does not run here.
                val result = reviewModel.acceptScannedBarcode(
                    code = value,
                    symbology = barcodeSymbologyName(barcode.format),
                    context = ActiveTenantSession.context(),
                )
                renderReview()
                // Barcode-string level hook: runs after the scanner returned the decoded text.
                lookUpUnknownBarcode(value, result)
            }
            .addOnCanceledListener {
                // Cancellation is a normal user choice; no state changes.
            }
            .addOnFailureListener { error ->
                toast("Barcode scanner unavailable: ${error.localizedMessage ?: "check Google Play services and try again."}")
            }
    }

    /**
     * Local catalog first. Only when neither the on-phone inventory nor the business
     * catalog matched is Open Food Facts asked, and only for the barcode digits.
     * The result is shown as a draft suggestion; nothing is saved or written here.
     */
    private fun lookUpUnknownBarcode(
        code: String,
        result: com.collective.vision.inventory.ProductIdentificationResult?,
    ) {
        clearLookupSuggestion()
        val normalized = code.trim()
        val inPhoneInventory = state.products.any {
            it.barcode?.trim() == normalized || it.sku.trim() == normalized
        }
        val localMatch = inPhoneInventory ||
            result == null ||
            result.status == com.collective.vision.inventory.IdentificationStatus.MATCHED
        if (localMatch) return
        if (!lookupPrefs.getBoolean(KEY_LOOKUP_ENABLED, true)) return
        val generation = ++lookupGeneration
        lookupCode = normalized
        lookupPending = true
        renderReview()
        val tenantKey = ActiveTenantSession.context()?.tenantId
        thread(name = "off-barcode-lookup") {
            val outcome = productLookup.resolve(
                code = normalized,
                localMatch = false,
                tenantKey = tenantKey,
                lookupEnabled = true,
            )
            runOnUiThread {
                if (isFinishing || isDestroyed || generation != lookupGeneration) return@runOnUiThread
                lookupPending = false
                lookupOutcome = outcome
                renderReview()
            }
        }
    }

    private fun clearLookupSuggestion() {
        lookupGeneration++
        lookupCode = null
        lookupPending = false
        lookupOutcome = null
    }

    /** Attribution as a link. Opens the browser only when a person taps it. */
    private fun attributionLink(text: String, url: String) {
        reviewPanel.addView(TextView(this).apply {
            this.text = text
            textSize = 11f
            setTextColor(0xFF9BA3AA.toInt())
            paintFlags = paintFlags or android.graphics.Paint.UNDERLINE_TEXT_FLAG
            setPadding(0, dp(3), 0, dp(3))
            setOnClickListener {
                if (url.startsWith("https://")) {
                    runCatching { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) }
                }
            }
        })
    }

    private fun renderLookupSuggestion() {
        val code = lookupCode ?: return
        fun line(text: String, color: Int = 0xFFF2F0E9.toInt(), size: Float = 13f) {
            reviewPanel.addView(TextView(this).apply {
                this.text = text
                textSize = size
                setTextColor(color)
                setPadding(0, dp(3), 0, dp(3))
            })
        }
        reviewPanel.visibility = View.VISIBLE
        if (lookupPending) {
            line(ProductLookupCopy.LOOKING_UP, 0xFF9BA3AA.toInt())
            return
        }
        when (val outcome = lookupOutcome) {
            is ProductLookupOutcome.Found -> {
                val s = outcome.suggestion
                line(ProductLookupCopy.SUGGESTION_LABEL, 0xFFFFC857.toInt())
                line(s.titleLine())
                s.brandLine()?.let { line("Brand: $it") }
                line("Barcode: $code", 0xFF9BA3AA.toInt())
                reviewPanel.addView(actionButton(ProductLookupCopy.USE_SUGGESTION) {
                    showProductEditor(
                        existing = null,
                        scannedBarcode = code,
                        suggestedName = s.name,
                        suggestedDescription = s.descriptionDraft(),
                    )
                }, matchWidth())
                line(ProductLookupCopy.DISCLOSURE, 0xFF9BA3AA.toInt(), 11f)
                attributionLink(s.attributionText(), s.attributionUrl())
            }
            is ProductLookupOutcome.NotAvailable -> {
                line("${outcome.message} (barcode $code)", 0xFFFFC857.toInt())
                line(ProductLookupCopy.DISCLOSURE, 0xFF9BA3AA.toInt(), 11f)
                // No hit: link to the first database's homepage.
                val first = OpenFoodFactsConfig.SOURCES.first()
                attributionLink(first.attribution(), first.homepageUrl)
            }
            ProductLookupOutcome.InvalidCode -> {
                line("${ProductLookupCopy.NOT_FOUND} (barcode $code)", 0xFFFFC857.toInt())
                // Attribution is shown with every lookup result, including invalid codes.
                line(ProductLookupCopy.DISCLOSURE, 0xFF9BA3AA.toInt(), 11f)
                val first = OpenFoodFactsConfig.SOURCES.first()
                attributionLink(first.attribution(), first.homepageUrl)
            }
            else -> Unit
        }
    }

    private fun showSquareSetup() {
        AlertDialog.Builder(this)
            .setTitle("Square POS integration")
            .setMessage(
                "Square catalog import is being prepared. The mobile app will use a secure backend for seller authorization, catalog downloads, and inventory sync. No Square credentials are stored on this phone, and no live connection is active yet."
            )
            .setPositiveButton("OK", null)
            .show()
    }

    private fun showVendorSchedule() {
        fun showDetails(schedule: com.collective.vision.inventory.VendorDeliverySchedule) {
            val details = buildString {
                append(schedule.vendorName)
                append("\nExpected: ")
                append(java.text.DateFormat.getDateInstance().format(java.util.Date(schedule.deliveryDateEpochMillis)))
                schedule.deliveryWindow?.let { append("\nWindow: $it") }
                schedule.referenceNumber?.let { append("\nPO / reference: $it") }
                schedule.notes?.let { append("\n$it") }
            }
            val links = buildList {
                schedule.trackingUrl?.let { add("Open tracking link" to it) }
                schedule.vendorUrl?.let { add("Open vendor portal" to it) }
            }
            if (links.isEmpty()) {
                AlertDialog.Builder(this).setTitle("Delivery details").setMessage(details)
                    .setPositiveButton("Close", null).show()
            } else {
                AlertDialog.Builder(this).setTitle("Delivery details").setMessage(details)
                    .setItems(links.map { it.first }.toTypedArray()) { _, index ->
                        startActivity(android.content.Intent(
                            android.content.Intent.ACTION_VIEW,
                            android.net.Uri.parse(links[index].second)
                        ))
                    }
                    .setPositiveButton("Close", null).show()
            }
        }

        val entries = listOf("＋ Add delivery") + vendorSchedules.map { schedule ->
            "${schedule.vendorName} • ${java.text.DateFormat.getDateInstance().format(java.util.Date(schedule.deliveryDateEpochMillis))}" +
                (schedule.deliveryWindow?.let { " • $it" } ?: "")
        }
        AlertDialog.Builder(this)
            .setTitle("Vendor delivery schedule")
            .setItems(entries.toTypedArray()) { _, which ->
                if (which > 0) {
                    showDetails(vendorSchedules[which - 1])
                } else {
                    val form = LinearLayout(this).apply {
                        orientation = LinearLayout.VERTICAL
                        setPadding(dp(18), dp(8), dp(18), 0)
                    }
                    val vendor = field("Vendor name", "")
                    val date = field("Expected date (YYYY-MM-DD)", "")
                    val window = field("Delivery window (e.g. 9 AM–12 PM)", "")
                    val reference = field("PO / reference number", "")
                    val tracking = field("Tracking URL (HTTPS)", "")
                    val portal = field("Vendor portal URL (HTTPS)", "")
                    val notes = field("Notes", "")
                    listOf(vendor, date, window, reference, tracking, portal, notes).forEach(form::addView)
                    AlertDialog.Builder(this)
                        .setTitle("Add vendor delivery")
                        .setView(form)
                        .setNegativeButton("Cancel", null)
                        .setPositiveButton("Save") { _, _ ->
                            try {
                                val parsedDate = java.time.LocalDate.parse(date.text.toString().trim())
                                val epoch = parsedDate.atStartOfDay(java.time.ZoneId.systemDefault()).toInstant().toEpochMilli()
                                val schedule = com.collective.vision.inventory.VendorDeliverySchedule(
                                    id = UUID.randomUUID().toString(),
                                    vendorName = vendor.text.toString().trim(),
                                    deliveryDateEpochMillis = epoch,
                                    deliveryWindow = window.text.toString().trim().ifEmpty { null },
                                    referenceNumber = reference.text.toString().trim().ifEmpty { null },
                                    notes = notes.text.toString().trim().ifEmpty { null },
                                    trackingUrl = tracking.text.toString().trim().ifEmpty { null },
                                    vendorUrl = portal.text.toString().trim().ifEmpty { null },
                                )
                                val updated = vendorSchedules + schedule
                                vendorStore.save(updated)
                                vendorSchedules.clear()
                                vendorSchedules.addAll(updated)
                                toast("Delivery saved on this device.")
                            } catch (error: Exception) {
                                toast(error.message ?: "Check the vendor details, date, and HTTPS links.")
                            }
                        }
                        .show()
                }
            }
            .setNegativeButton("Close", null)
            .show()
    }


    private fun showApprovalPolicy() {
        val absolute = field("Units requiring approval (default 10)", state.approvalPolicy.absoluteThreshold.toString()).apply {
            inputType = android.text.InputType.TYPE_CLASS_NUMBER
        }
        val percent = field("Percent variance requiring approval (default 20)", state.approvalPolicy.percentThreshold.toString()).apply {
            inputType = android.text.InputType.TYPE_CLASS_NUMBER
        }
        val form = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(18), dp(8), dp(18), 0); addView(absolute); addView(percent) }
        AlertDialog.Builder(this).setTitle("Management approval thresholds")
            .setMessage("A change is held for approval when either threshold is met: absolute unit difference OR percentage of current stock.")
            .setView(form).setNegativeButton("Cancel", null).setPositiveButton("Save", null)
            .create().also { dialog ->
                dialog.setOnShowListener {
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener {
                        val units = absolute.text.toString().toIntOrNull()
                        val pct = percent.text.toString().toIntOrNull()
                        if (units == null || units !in 1..100000 || pct == null || pct !in 1..1000) {
                            toast("Enter units from 1–100000 and percent from 1–1000.")
                            return@setOnClickListener
                        }
                        // Threshold change: named manager or owner, online (Privacy Guardian item 4, 2026-12-16).
                        val approver = startOfficialGate(
                            requireManagerOrOwner = true, roleMessage = NamedApproverGate.MANAGER_ROLE_MESSAGE,
                        ) ?: return@setOnClickListener
                        val previous = state.approvalPolicy
                        AlertDialog.Builder(this@InventoryActivity)
                            .setTitle("Confirm product change")
                            .setMessage(
                                NamedApproverGate.actionConfirmationSummary(
                                    approver, "Change approval thresholds",
                                    listOf(
                                        "Units: ${previous.absoluteThreshold} → $units",
                                        "Percent: ${previous.percentThreshold} → $pct",
                                    ),
                                ),
                            )
                            .setNegativeButton("Back", null)
                            .setPositiveButton("Confirm and save") { _, _ ->
                                val confirmed = recheckOfficialGate(approver, false, requireManagerOrOwner = true)
                                    ?: return@setPositiveButton
                                persist(
                                    withAudit(
                                        state.copy(approvalPolicy = com.collective.vision.inventory.InventoryApprovalPolicy(units, pct)),
                                        confirmed, "approval-threshold", "", "", "",
                                    ),
                                )
                                dialog.dismiss()
                            }
                            .show()

                    }
                }
            }.show()
    }

    private fun showManagerPinSetup() {
        if (managerPinVault.isEnrolled()) { toast("A manager offline PIN is already enrolled on this device."); return }
        val form = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(18), dp(8), dp(18), 0) }
        val manager = field("Manager identifier (local label)", "")
        val pin = field("Choose a 6+ digit manager PIN", "").apply { inputType = android.text.InputType.TYPE_CLASS_NUMBER or android.text.InputType.TYPE_NUMBER_VARIATION_PASSWORD }
        val confirm = field("Confirm manager PIN", "").apply { inputType = android.text.InputType.TYPE_CLASS_NUMBER or android.text.InputType.TYPE_NUMBER_VARIATION_PASSWORD }
        form.addView(manager); form.addView(pin); form.addView(confirm)
        AlertDialog.Builder(this).setTitle("Enroll offline manager PIN")
            .setMessage("The PIN is encrypted using Android Keystore and stored only on this device. Only an authorized manager should enroll it. The manager identifier is a local label, not a verified company account.")
            .setView(form).setNegativeButton("Cancel", null).setPositiveButton("Enroll", null)
            .create().also { dialog ->
                dialog.setOnShowListener {
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener {
                        val first = pin.text.toString(); val second = confirm.text.toString()
                        if (first != second) { toast("PIN entries do not match."); return@setOnClickListener }
                        try { managerPinVault.enroll(manager.text.toString(), first.toCharArray()); toast("Offline manager PIN enrolled securely on this device."); dialog.dismiss(); buildScreen(); renderProducts() }
                        catch (error: Exception) { toast(error.message ?: "Could not enroll manager PIN.") }
                    }
                }
            }.show()
    }

    private fun showPendingApprovals() {
        if (state.pendingApprovals.isEmpty()) {
            AlertDialog.Builder(this).setTitle("Management approvals")
                .setMessage("No inventory changes are waiting for approval. Account-based approval will be enabled when secure organization sign-in is connected. Offline PIN approval is available after local manager enrollment.")
                .setPositiveButton("Close", null).show(); return
        }
        val pending = state.pendingApprovals
        val labels = pending.map { item ->
            val name = state.products.firstOrNull { it.id == item.preview.productId }?.name ?: "Unknown product"
            "$name  •  ${item.preview.previousQuantity} → ${item.preview.newQuantity}\nSubmitted by ${item.submittedBy}"
        }
        AlertDialog.Builder(this).setTitle("Pending management approvals")
            .setItems(labels.toTypedArray()) { _, index -> showApprovalDecision(pending[index].id) }
            .setNegativeButton("Close", null).show()
    }

    private fun showApprovalDecision(requestId: String) {
        val pending = state.pendingApprovals.firstOrNull { it.id == requestId } ?: return
        if (!managerPinVault.isEnrolled()) {
            AlertDialog.Builder(this).setTitle("Manager verification required")
                .setMessage("Enroll an offline manager PIN before approving or rejecting counts. Online account approval is not yet connected.")
                .setPositiveButton("Enroll PIN") { _, _ -> showManagerPinSetup() }.setNegativeButton("Close", null).show(); return
        }
        val form = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(18), dp(8), dp(18), 0) }
        val pin = field("Manager PIN", "").apply { inputType = android.text.InputType.TYPE_CLASS_NUMBER or android.text.InputType.TYPE_NUMBER_VARIATION_PASSWORD }
        val reason = field("Decision reason (required)", "")
        val productName = state.products.firstOrNull { it.id == pending.preview.productId }?.name ?: "Product"
        form.addView(TextView(this).apply { text = "$productName\n${pending.preview.previousQuantity} → ${pending.preview.newQuantity}\nSubmitted by: ${pending.submittedBy}\nReason: ${pending.request.reason}"; setTextColor(0xFF202020.toInt()) })
        form.addView(pin); form.addView(reason)
        AlertDialog.Builder(this).setTitle("Verify manager decision").setView(form)
            .setNeutralButton("Reject", null).setNegativeButton("Cancel", null).setPositiveButton("Approve", null)
            .create().also { dialog ->
                dialog.setOnShowListener {
                    fun decide(approved: Boolean) {
                        // Policy A: the offline manager PIN path cannot make official writes while offline.
                        // The decision needs a named signed-in manager or owner with a validated network, plus the PIN.
                        val approver = startOfficialGate(
                            requireManagerOrOwner = true, roleMessage = NamedApproverGate.MANAGER_ROLE_MESSAGE,
                        ) ?: return
                        val managerId = managerPinVault.verify(pin.text.toString().toCharArray())
                        if (managerId == null) { toast("Manager PIN was not accepted, or the temporary lockout is active."); return }
                        val confirmed = recheckOfficialGate(approver, false, requireManagerOrOwner = true) ?: return
                        val result = decideInventoryApproval(state, requestId, confirmed.userId, ManagerApprovalMethod.OFFLINE_PIN, approved, reason.text.toString(), UUID.randomUUID().toString(), System.currentTimeMillis())
                        when (result) {
                            is InventorySubmissionResult.Applied -> {
                                persist(withAudit(result.state, confirmed, if (approved) "approval-approved" else "approval-rejected", pending.preview.productId, productName, ""))
                                dialog.dismiss()
                            }
                            is InventorySubmissionResult.Pending -> toast("Unexpected pending result.")
                            is InventorySubmissionResult.Rejected -> toast(result.reason)
                        }
                    }
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener { decide(true) }
                    dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener { decide(false) }
                }
            }.show()
    }
    /** Shows the named-approver audit records for the active business only (tenant-filtered). */
    private fun showApprovalRecords() {
        val tenantId = ActiveTenantSession.context()?.tenantId
        val entries = NamedApproverGate.auditForTenant(state.productChangeAudit, tenantId).asReversed()
        val message = if (tenantId == null) {
            "Sign in to a business to see its approval records."
        } else if (entries.isEmpty()) {
            "No approval records for this business yet."
        } else {
            entries.take(100).joinToString("\n\n") { e ->
                "${e.action}  •  ${e.productName} ${e.sku}\nApprover: ${e.approverUserId} (${e.approverRole})" +
                    (if (e.selfApproved) "  •  self-approved" else "") +
                    "\n${java.text.DateFormat.getDateTimeInstance().format(java.util.Date(e.occurredAtEpochMillis))}"
            }
        }
        AlertDialog.Builder(this)
            .setTitle("Approval records for this business")
            .setMessage(message)
            .setPositiveButton("Close", null)
            .show()
    }

    private fun showHistory() {
        if (state.movements.isEmpty()) {
            // Approval records can exist before any stock movement (for example a product add).
            AlertDialog.Builder(this)
                .setTitle("Stock history")
                .setMessage("No stock movements yet.")
                .setNeutralButton("APPROVAL RECORDS") { _, _ -> showApprovalRecords() }
                .setPositiveButton("Close", null)
                .show()
            return
        }
        val movements = state.movements.asReversed().take(100)
        val lines = movements.map { movement ->
            val productName = state.products.firstOrNull { it.id == movement.productId }?.name ?: "Archived product"
            "$productName  •  ${movement.operation}\n" +
                "${movement.previousQuantity} → ${movement.newQuantity}  (${if (movement.delta >= 0) "+" else ""}${movement.delta})\n" +
                "${movement.reason}  •  ${java.text.DateFormat.getDateTimeInstance().format(java.util.Date(movement.occurredAtEpochMillis))}"
        }
        AlertDialog.Builder(this)
            .setTitle("Stock history — select a movement")
            .setNeutralButton("APPROVAL RECORDS") { _, _ -> showApprovalRecords() }
            .setItems(lines.toTypedArray()) { _, index ->
                val selected = movements[index]
                val alreadyReversed = state.movements.any { it.reversalOfMovementId == selected.id }
                val isReversal = selected.reversalOfMovementId != null
                val productName = state.products.firstOrNull { it.id == selected.productId }?.name ?: "Archived product"
                val details = "Product: $productName\nBefore: ${selected.previousQuantity}\nAfter: ${selected.newQuantity}\nReason: ${selected.reason}" +
                    if (alreadyReversed || isReversal) "\n\nThis entry cannot be reversed again." else ""
                val detailDialog = AlertDialog.Builder(this)
                    .setTitle("Movement details")
                    .setMessage(details)
                    .setPositiveButton("Close", null)
                if (!alreadyReversed && !isReversal) {
                    detailDialog.setNeutralButton("REVERSE") { _, _ -> promptMovementReversal(selected.id) }
                }
                detailDialog.show()
            }
            .setPositiveButton("Close", null)
            .show()
    }

    private fun promptMovementReversal(movementId: String) {
        val reason = field("Reason for correction (required)", "")
        AlertDialog.Builder(this)
            .setTitle("Reverse stock movement?")
            .setMessage("The original entry will remain in history. A separate compensating entry will be added only after you confirm.")
            .setView(reason)
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Review reversal", null)
            .create().also { dialog ->
                dialog.setOnShowListener {
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener {
                        val explanation = reason.text.toString().trim()
                        if (explanation.isEmpty()) {
                            toast("Enter a reason for the correction.")
                            return@setOnClickListener
                        }
                        // Reversal: named manager or owner only, online (Privacy Guardian item 4, 2026-12-16).
                        val reversalApprover = startOfficialGate(
                            requireManagerOrOwner = true, roleMessage = NamedApproverGate.REVERSAL_ROLE_MESSAGE,
                        ) ?: return@setOnClickListener
                        AlertDialog.Builder(this)
                            .setTitle("Confirm reversal")
                            .setMessage(
                                NamedApproverGate.actionConfirmationSummary(
                                    reversalApprover, "Reverse stock movement",
                                    listOf(
                                        "Original movement: $movementId",
                                        "Correction reason: $explanation",
                                        "This will append a new stock movement and change the current quantity.",
                                        "The original entry stays in history.",
                                    ),
                                ),
                            )
                            .setNegativeButton("Go back", null)
                            .setPositiveButton("Confirm reversal") { _, _ ->
                                val confirmed = recheckOfficialGate(
                                    reversalApprover, false, requireManagerOrOwner = true,
                                    roleMessage = NamedApproverGate.REVERSAL_ROLE_MESSAGE,
                                ) ?: return@setPositiveButton
                                val original = state.movements.firstOrNull { it.id == movementId }
                                val product = original?.let { m -> state.products.firstOrNull { it.id == m.productId } }
                                when (val result = reverseInventoryMovement(
                                    state = state,
                                    movementId = movementId,
                                    confirmed = true,
                                    reversalMovementId = UUID.randomUUID().toString(),
                                    actorId = confirmed.userId,
                                    reason = explanation,
                                    occurredAtEpochMillis = System.currentTimeMillis(),
                                )) {
                                    is InventoryResult.Success -> persist(
                                        withAudit(result.state, confirmed, "reversal", original?.productId ?: movementId, product?.name ?: "", product?.sku ?: ""),
                                    )
                                    is InventoryResult.Rejected -> toast(result.reason)
                                }
                            }
                            .show()
                        dialog.dismiss()
                    }
                }
            }.show()
    }

    private fun showTestCatalogMode() {
        if (loadError != null) {
            toast("Inventory could not be loaded safely, so test mode was left unchanged.")
            return
        }
        val enabled = testModeStore.isEnabled()
        if (decideTestModeToggle(managerPinVault.isEnrolled(), managerPinAccepted = false) == TestModeToggleResult.PIN_REQUIRED) {
            AlertDialog.Builder(this)
                .setTitle("Manager PIN required")
                .setMessage(
                    "Test mode can change only after a manager offline PIN is enrolled on this device and the PIN is accepted. " +
                        "Until then the sample catalog is not written. Products already saved stay on this device.",
                )
                .setPositiveButton("Enroll PIN") { _, _ -> showManagerPinSetup() }
                .setNegativeButton("Close", null)
                .show()
            return
        }
        val pin = field("Manager PIN", "").apply {
            inputType = android.text.InputType.TYPE_CLASS_NUMBER or android.text.InputType.TYPE_NUMBER_VARIATION_PASSWORD
        }
        val message = if (enabled) {
            "Test mode is on. An empty saved inventory is filled with the Smith's Woods Cross sample catalog, and that list is written on this device.\n\nProducts already saved stay on this device. Turning test mode off leaves them in place.\n\nEnter the manager PIN to change test mode."
        } else {
            "Test mode is off. An empty saved inventory stays empty, and the sample catalog is not written.\n\nTurn test mode on only for an explicit catalog test. Products already saved stay on this device either way.\n\nEnter the manager PIN to change test mode."
        }
        AlertDialog.Builder(this)
            .setTitle(if (enabled) "Test mode is on" else "Test mode is off")
            .setMessage(message)
            .setView(pin)
            .setNegativeButton("Cancel", null)
            .setPositiveButton(if (enabled) "Turn test mode off" else "Turn test mode on") { _, _ ->
                val managerId = managerPinVault.verify(pin.text.toString().toCharArray())
                when (decideTestModeToggle(managerPinEnrolled = true, managerPinAccepted = managerId != null)) {
                    TestModeToggleResult.ALLOWED -> applyTestCatalogMode(
                        turningOn = !enabled,
                        seedActorId = managerId ?: TEST_SEED_ACTOR_ID,
                    )
                    TestModeToggleResult.PIN_REJECTED -> toast("Manager PIN was not accepted, or the temporary lockout is active.")
                    TestModeToggleResult.PIN_REQUIRED -> toast("Enroll a manager PIN before changing test mode.")
                }
            }
            .show()
    }

    private fun applyTestCatalogMode(turningOn: Boolean, seedActorId: String) {
        try {
            testModeStore.setEnabled(turningOn)
        } catch (error: Exception) {
            toast(error.message ?: "Could not update test mode.")
            return
        }
        val decision = decideTestCatalogSeed(
            state,
            turningOn,
            seedOccurredAtEpochMillis = System.currentTimeMillis(),
            seedActorId = seedActorId,
        )
        if (decision.persist) {
            try {
                store.save(decision.state)
                state = decision.state
                toast("Test mode is on. The sample catalog was saved because inventory was empty.")
            } catch (error: Exception) {
                toast(error.message ?: "Test mode is on, but the sample catalog could not be saved.")
            }
        } else if (turningOn) {
            toast("Test mode is on. Products already saved were left unchanged.")
        } else {
            toast("Test mode is off. Products already saved were left unchanged.")
        }
        renderProducts()
    }

    private fun persist(next: InventoryState) {
        try {
            store.save(next)
            state = next
            loadError = null
            renderProducts()
        } catch (error: Exception) {
            toast(error.message ?: "Could not save inventory.")
        }
    }

    private fun field(hintText: String, value: String): EditText = EditText(this).apply {
        hint = hintText
        setSingleLine(true)
        setText(value)
    }

    private fun caption(text: String) = TextView(this).apply {
        this.text = text
        setTextColor(0xFFB7B0A1.toInt())
        textSize = 13f
        setPadding(0, dp(4), 0, dp(8))
    }

    private fun sectionHeading(label: String) = TextView(this).apply {
        text = label
        textSize = 12f
        setTextColor(0xFFFFC857.toInt())
        setPadding(0, dp(14), 0, dp(8))
    }

    private fun messageCard(message: String) = TextView(this).apply {
        text = message
        textSize = 14f
        setTextColor(0xFFF2F0E9.toInt())
        setPadding(dp(12), dp(18), dp(12), dp(18))
    }

    private fun actionButton(label: String, action: () -> Unit) = Button(this).apply {
        text = label
        textSize = 12f
        setOnClickListener { action() }
    }

    private fun matchWidth() = LinearLayout.LayoutParams(-1, -2).apply {
        bottomMargin = dp(8)
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    /**
     * Review panel for a product-identification result (issue #68), the Android
     * counterpart of the iOS review section in draft PR #112. Picking or rejecting a
     * candidate never changes stock; manual search and the existing count flow stay.
     */
    private fun renderReview() {
        if (!::reviewPanel.isInitialized) return
        reviewModel.consumeSearchSuggestion()?.let { searchInput.setText(it) }
        reviewPanel.removeAllViews()
        val result = reviewModel.identification
        val presentation = reviewModel.presentation()
        if (result == null || presentation == null) {
            reviewPanel.visibility = View.GONE
            return
        }
        reviewPanel.visibility = View.VISIBLE
        reviewPanel.addView(sectionHeading(presentation.title.uppercase()))
        reviewPanel.addView(TextView(this).apply {
            text = presentation.message
            textSize = 13f
            setTextColor(0xFFF2F0E9.toInt())
        })
        val chosen = (reviewModel.choice as? IdentificationPick.Picked)?.productId
        presentation.choices.forEach { option ->
            val productId = option.productId
            val label = if (productId != null && productId == chosen) "✓ ${option.title}" else option.title
            val button = actionButton(label) {
                when {
                    productId != null -> reviewModel.pick(productId)
                    result.method == IdentificationMethod.OCR &&
                        reviewModel.choice == IdentificationPick.Pending -> reviewModel.reject()
                    else -> {
                        reviewModel.dismiss()
                        searchInput.requestFocus()
                    }
                }
                renderReview()
            }
            reviewPanel.addView(button, matchWidth())
        }
        if (result.method == IdentificationMethod.OCR && reviewModel.choice != IdentificationPick.Pending) {
            reviewPanel.addView(actionButton("CLOSE REVIEW") {
                reviewModel.dismiss()
                searchInput.requestFocus()
                renderReview()
            }, matchWidth())
        }
        val status = reviewModel.error ?: reviewModel.confirmation
        if (!status.isNullOrBlank() && status != result.note) {
            reviewPanel.addView(TextView(this).apply {
                text = status
                textSize = 13f
                setTextColor(if (reviewModel.error != null) 0xFFFFB4AB.toInt() else 0xFFFFC857.toInt())
                setPadding(0, dp(4), 0, dp(4))
            })
        }
        renderLookupSuggestion()
        reviewPanel.addView(TextView(this).apply {
            text = "Choosing a candidate does not change stock. A named person confirms any count."
            textSize = 11f
            setTextColor(0xFF9BA3AA.toInt())
            setPadding(0, dp(6), 0, 0)
        })
    }

    private fun barcodeSymbologyName(format: Int): String = BarcodeSymbologyNormalizer.normalize(
        when (format) {
            Barcode.FORMAT_EAN_13 -> "ean13"
            Barcode.FORMAT_EAN_8 -> "ean8"
            Barcode.FORMAT_UPC_A -> "upca"
            Barcode.FORMAT_UPC_E -> "upce"
            Barcode.FORMAT_CODE_128 -> "code128"
            Barcode.FORMAT_CODE_39 -> "code39"
            Barcode.FORMAT_CODE_93 -> "code93"
            Barcode.FORMAT_CODABAR -> "codabar"
            Barcode.FORMAT_ITF -> "itf"
            Barcode.FORMAT_QR_CODE -> "qr"
            Barcode.FORMAT_PDF417 -> "pdf417"
            Barcode.FORMAT_AZTEC -> "aztec"
            Barcode.FORMAT_DATA_MATRIX -> "datamatrix"
            else -> "unknown"
        },
    )

    private companion object {
        const val REQUEST_LABEL_IMAGE = 4107
        const val KEY_LOOKUP_ENABLED = "online_lookup_enabled"
    }
    private fun toast(message: String) = Toast.makeText(this, message, Toast.LENGTH_LONG).show()
}
