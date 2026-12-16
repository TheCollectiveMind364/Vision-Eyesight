package com.collective.vision.inventory

import android.app.AlertDialog
import android.content.Context
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.TextView
import com.collective.vision.InventoryActivity
import com.collective.vision.auth.ActiveTenantSession
import com.collective.vision.auth.TenantMembership
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowDialog
import org.robolectric.shadows.ShadowLooper

/**
 * Privacy Guardian R7 (2026-12-16). Replaces the tautological
 * lookupDoesNotChangeProductsStockOrMovements test.
 *
 * Drives the real InventoryActivity with Robolectric: the real AndroidInventoryStore
 * (SharedPreferences), the real IdentificationReviewModel, the real unknown-barcode
 * lookup hook (lookUpUnknownBarcode, called by the scanner success listener), the real
 * suggestion rendering, the real "USE SUGGESTION IN ADD PRODUCT" button, the real Add product
 * editor, the named-approver confirmation and the persist path.
 * JVM test; not run on device. The GMS scanner UI itself is not driven (it needs Play services).
 * The test repeats the two calls in the scanner success listener (InventoryActivity, acceptScannedBarcode
 * then lookUpUnknownBarcode) by reflection, because that listener only runs from Play services.
 * Updated 2026-12-16 for the named-approver gate and the dialog.show() fix.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class InventoryActivityLookupNoWriteTest {
    private val unknownCode = "3017620422003"
    private val hitBody =
        """{"code":"3017620422003","errors":[],"product":{"brands":"Ferrero, Nutella","code":"3017620422003","product_name":"Nutella","quantity":"400 g"},"result":{"id":"product_found"},"status":"success"}"""
    private val userA = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
    private val tenantA = "11111111-1111-4111-8111-111111111111"

    private class FakeTransport(val body: String) : ProductLookupTransport {
        val requests = mutableListOf<LookupHttpRequest>()
        override fun execute(request: LookupHttpRequest): LookupHttpResponse {
            synchronized(requests) { requests.add(request) }
            return LookupHttpResponse(200, body)
        }
    }

    private var networkOnline = true

    @Before fun setUp() {
        org.robolectric.RuntimeEnvironment.getApplication()
            .getSharedPreferences("collective_inventory", Context.MODE_PRIVATE).edit().clear().commit()
        ActiveTenantSession.clear()
    }

    @After fun tearDown() {
        ActiveTenantSession.clear()
    }

    private fun signInNamed(role: String = "staff") {
        ActiveTenantSession.select(userA, TenantMembership(tenantId = tenantA, role = role, active = true))
    }

    private fun savedRaw(): String? = org.robolectric.RuntimeEnvironment.getApplication()
        .getSharedPreferences("collective_inventory", Context.MODE_PRIVATE).getString("inventory_state", null)

    private fun launch(fake: FakeTransport): InventoryActivity {
        val controller = Robolectric.buildActivity(InventoryActivity::class.java)
        controller.get().lookupTransportForTests = fake
        // Existing gate tests assume a validated network; network cases set this explicitly.
        controller.get().networkStatusForTests = NetworkStatus { networkOnline }
        return controller.setup().get()
    }

    /** Same calls the scanner success listener makes after the decoded text arrives. */
    private fun scanThroughActivityHook(activity: InventoryActivity, code: String) {
        val reviewModel = InventoryActivity::class.java.getDeclaredField("reviewModel")
            .apply { isAccessible = true }.get(activity) as IdentificationReviewModel
        val result = reviewModel.acceptScannedBarcode(code, "EAN_13", null)
        InventoryActivity::class.java.getDeclaredMethod("renderReview").apply { isAccessible = true }.invoke(activity)
        InventoryActivity::class.java
            .getDeclaredMethod("lookUpUnknownBarcode", String::class.java, ProductIdentificationResult::class.java)
            .apply { isAccessible = true }.invoke(activity, code, result)
    }

    private fun waitForLookup(fake: FakeTransport) {
        val deadline = System.currentTimeMillis() + 10_000
        while (System.currentTimeMillis() < deadline) {
            ShadowLooper.idleMainLooper()
            if (synchronized(fake.requests) { fake.requests.isNotEmpty() }) break
            Thread.sleep(20)
        }
        repeat(20) { ShadowLooper.idleMainLooper(); Thread.sleep(10) }
    }

    private fun allViews(root: View): List<View> {
        val out = mutableListOf(root)
        if (root is ViewGroup) for (i in 0 until root.childCount) out += allViews(root.getChildAt(i))
        return out
    }

    private fun findButton(root: View, text: String): Button? =
        allViews(root).filterIsInstance<Button>().firstOrNull { it.text.toString() == text }

    private fun texts(root: View): List<String> =
        allViews(root).filterIsInstance<TextView>().map { it.text.toString() }

    private fun shownDialog(title: String): AlertDialog? =
        ShadowDialog.getShownDialogs().filterIsInstance<AlertDialog>()
            .lastOrNull { it.isShowing && shadowTitle(it) == title }

    private fun shadowTitle(d: AlertDialog): String? =
        d.window?.decorView?.let { texts(it) }?.firstOrNull { it in setOf("Add product", "Edit product", "Confirm product change", "Product change not saved") }
        ?: d.window?.decorView?.let { texts(it) }?.firstOrNull { it.startsWith("Archive ") || it.startsWith("Restore ") }

    private fun dialogText(d: AlertDialog): List<String> = texts(d.window!!.decorView)

    private fun assertNoWrites(before: InventoryState, rawBefore: String?, activity: InventoryActivity) {
        val after = AndroidInventoryStore(activity).load()
        assertEquals(before, after)
        assertEquals(rawBefore, savedRaw())
        assertTrue(after.movements.isEmpty())
        assertTrue(after.pendingApprovals.isEmpty())
        assertTrue(after.approvalHistory.isEmpty())
        assertTrue(after.productChangeAudit.isEmpty())
    }

    /** Scan an unknown code and tap the real "USE SUGGESTION IN ADD PRODUCT" button. Returns the opened editor. */
    private fun suggestionEditor(activity: InventoryActivity, fake: FakeTransport): AlertDialog {
        scanThroughActivityHook(activity, unknownCode)
        waitForLookup(fake)
        val use = findButton(activity.window.decorView, ProductLookupCopy.USE_SUGGESTION)
        assertNotNull("USE SUGGESTION button missing", use)
        use!!.performClick()
        ShadowLooper.idleMainLooper()
        val editor = shownDialog("Add product")
        assertNotNull("Add product dialog did not open from the suggestion", editor)
        return editor!!
    }

    private fun fillRequired(editor: AlertDialog) {
        val fields = allViews(editor.window!!.decorView).filterIsInstance<EditText>()
        fields[1].setText("NUTELLA-TEST-1")
        fields[3].setText("Shelf A")
    }

    @Test fun unknownScanAndSuggestionWriteNothingUntilThePersonTapsSave() {
        val fake = FakeTransport(hitBody)
        val activity = launch(fake)
        val before = AndroidInventoryStore(activity).load()
        val rawBefore = savedRaw()

        scanThroughActivityHook(activity, unknownCode)
        waitForLookup(fake)

        assertEquals("lookup should send exactly one request", 1, synchronized(fake.requests) { fake.requests.size })
        val shown = texts(activity.window.decorView)
        assertTrue("suggestion label missing: $shown", shown.contains(ProductLookupCopy.SUGGESTION_LABEL))
        assertTrue("suggested name missing: $shown", shown.any { it.startsWith("Nutella") })
        assertNoWrites(before, rawBefore, activity)

        // The real suggestion button now opens the prefilled Add product form (dialog.show() fix).
        val use = findButton(activity.window.decorView, ProductLookupCopy.USE_SUGGESTION)
        assertNotNull("USE SUGGESTION button missing", use)
        use!!.performClick()
        ShadowLooper.idleMainLooper()
        val editor = shownDialog("Add product")
        assertNotNull("Add product dialog did not open", editor)
        val fields = allViews(editor!!.window!!.decorView).filterIsInstance<EditText>()
        assertEquals("Nutella", fields[0].text.toString())
        assertEquals(unknownCode, fields[2].text.toString())
        assertNoWrites(before, rawBefore, activity)

        editor.getButton(AlertDialog.BUTTON_NEGATIVE).performClick()
        ShadowLooper.idleMainLooper()
        assertNoWrites(before, rawBefore, activity)
    }

    @Test fun theEditorsSaveListenerIsTheOnlyWriteAndKeepsStockAtZero() {
        signInNamed()
        val fake = FakeTransport(hitBody)
        val activity = launch(fake)
        val before = AndroidInventoryStore(activity).load()
        val rawBefore = savedRaw()
        val editor = suggestionEditor(activity, fake)
        fillRequired(editor)
        assertNoWrites(before, rawBefore, activity)

        editor.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        // Save opens the named-approver confirmation; still nothing written.
        val confirm = shownDialog("Confirm product change")
        assertNotNull("confirmation did not open", confirm)
        assertNoWrites(before, rawBefore, activity)

        confirm!!.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val after = AndroidInventoryStore(activity).load()
        assertEquals(before.products.size + 1, after.products.size)
        assertEquals(0, after.products.last().onHand)
    }

    @Test fun localMatchScanMakesNoLookupRequestAndWritesNothing() {
        val fake = FakeTransport(hitBody)
        val store = AndroidInventoryStore(org.robolectric.RuntimeEnvironment.getApplication())
        val seeded = store.load().let {
            it.copy(products = it.products + InventoryProduct(id = "local-1", name = "Local Nutella", sku = "L-1", barcode = unknownCode, location = "A", onHand = 3))
        }
        store.save(seeded)
        val activity = launch(fake)
        val rawBefore = savedRaw()
        scanThroughActivityHook(activity, unknownCode)
        repeat(20) { ShadowLooper.idleMainLooper(); Thread.sleep(10) }
        assertTrue(synchronized(fake.requests) { fake.requests.isEmpty() })
        assertEquals(seeded, store.load())
        assertEquals(rawBefore, savedRaw())
    }

    // ---- Named-approver gate (2026-12-16) ----

    @Test fun namedApproverSaveSucceedsAndRecordsTheNamedApprover() {
        signInNamed("manager")
        val activity = launch(FakeTransport(hitBody))
        findButton(activity.window.decorView, "＋  ADD PRODUCT")!!.performClick()
        ShadowLooper.idleMainLooper()
        val editor = shownDialog("Add product")
        assertNotNull("ADD PRODUCT did not open the editor", editor)
        val fields = allViews(editor!!.window!!.decorView).filterIsInstance<EditText>()
        fields[0].setText("Named Save Soda")
        fields[1].setText("NS-1")
        fields[3].setText("Shelf B")
        editor.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val confirm = shownDialog("Confirm product change")!!
        val summary = dialogText(confirm)
        assertTrue("summary names approver: $summary", summary.any { it.contains("Approver: user aaaaaaaa (Manager)") })
        assertTrue(summary.any { it.contains("approving your own change") })
        confirm.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()

        val after = AndroidInventoryStore(activity).load()
        assertEquals("Named Save Soda", after.products.single().name)
        val audit = after.productChangeAudit.single()
        assertEquals(userA, audit.approverUserId)
        assertEquals("manager", audit.approverRole)
        assertEquals(tenantA, audit.tenantId)
        assertEquals("add", audit.action)
        assertTrue(audit.selfApproved)
        // Round trip through the real store keeps the audit record.
        assertEquals(after, AndroidInventoryStore(activity).load())
    }

    @Test fun editProductAlsoGoesThroughTheNamedApproverGate() {
        signInNamed()
        val store = AndroidInventoryStore(org.robolectric.RuntimeEnvironment.getApplication())
        store.save(InventoryState(products = listOf(InventoryProduct(id = "p1", name = "Old", sku = "OLD-1", location = "A", onHand = 2))))
        val activity = launch(FakeTransport(hitBody))
        val edit = findButton(activity.window.decorView, "EDIT")
        assertNotNull("EDIT button missing", edit)
        edit!!.performClick()
        ShadowLooper.idleMainLooper()
        val editor = shownDialog("Edit product")
        assertNotNull("EDIT did not open the editor", editor)
        allViews(editor!!.window!!.decorView).filterIsInstance<EditText>()[0].setText("New name")
        editor.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        assertEquals("Old", store.load().products.single().name)
        shownDialog("Confirm product change")!!.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val after = store.load()
        assertEquals("New name", after.products.single().name)
        assertEquals(2, after.products.single().onHand)
        assertEquals("edit", after.productChangeAudit.single().action)
        assertEquals(userA, after.productChangeAudit.single().approverUserId)
    }

    @Test fun offlineSaveIsBlockedWithExplanationAndNoWrite() {
        ActiveTenantSession.clear() // offline mode clears the session
        val activity = launch(FakeTransport(hitBody))
        val before = AndroidInventoryStore(activity).load()
        val rawBefore = savedRaw()
        findButton(activity.window.decorView, "＋  ADD PRODUCT")!!.performClick()
        ShadowLooper.idleMainLooper()
        val editor = shownDialog("Add product")!!
        val fields = allViews(editor.window!!.decorView).filterIsInstance<EditText>()
        fields[0].setText("Offline Soda")
        fields[1].setText("OFF-1")
        fields[3].setText("Shelf C")
        editor.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val blocked = shownDialog("Product change not saved")
        assertNotNull("offline explanation not shown", blocked)
        assertTrue(dialogText(blocked!!).any { it.contains(NamedApproverGate.OFFLINE_MESSAGE) })
        assertNull(shownDialog("Confirm product change"))
        assertNoWrites(before, rawBefore, activity)
    }

    @Test fun suggestionPrefillsWritesNothingUntilNamedConfirmationOnlineAndThenSaves() {
        signInNamed()
        val fake = FakeTransport(hitBody)
        val activity = launch(fake)
        val before = AndroidInventoryStore(activity).load()
        val rawBefore = savedRaw()
        val editor = suggestionEditor(activity, fake)
        val fields = allViews(editor.window!!.decorView).filterIsInstance<EditText>()
        assertEquals("Nutella", fields[0].text.toString())
        assertEquals(unknownCode, fields[2].text.toString())
        assertTrue(fields[4].text.toString().contains("Open Food Facts"))
        fillRequired(editor)
        assertNoWrites(before, rawBefore, activity)

        editor.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val confirm = shownDialog("Confirm product change")!!
        // Backing out of the confirmation writes nothing.
        confirm.getButton(AlertDialog.BUTTON_NEGATIVE).performClick()
        ShadowLooper.idleMainLooper()
        assertNoWrites(before, rawBefore, activity)

        editor.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        shownDialog("Confirm product change")!!.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val after = AndroidInventoryStore(activity).load()
        assertEquals(1, after.products.size)
        assertEquals("Nutella", after.products.single().name)
        assertEquals(unknownCode, after.products.single().barcode)
        assertEquals(0, after.products.single().onHand)
        assertEquals(userA, after.productChangeAudit.single().approverUserId)
    }

    @Test fun suggestionConfirmedAfterGoingOfflineIsBlockedWithNoWrite() {
        signInNamed()
        val fake = FakeTransport(hitBody)
        val activity = launch(fake)
        val before = AndroidInventoryStore(activity).load()
        val rawBefore = savedRaw()
        val editor = suggestionEditor(activity, fake)
        fillRequired(editor)
        editor.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val confirm = shownDialog("Confirm product change")!!
        ActiveTenantSession.clear() // goes offline before confirming
        confirm.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        assertNotNull(shownDialog("Product change not saved"))
        assertNoWrites(before, rawBefore, activity)
    }

    // ---- R8 archive/restore gate and R9 tenant check (Privacy Guardian re-review, 2026-12-16) ----

    private val tenantB = "22222222-2222-4222-8222-222222222222"

    private fun seedProduct(archived: Boolean = false): AndroidInventoryStore {
        val store = AndroidInventoryStore(org.robolectric.RuntimeEnvironment.getApplication())
        store.save(InventoryState(products = listOf(InventoryProduct(id = "p1", name = "Archive Me", sku = "ARC-1", location = "A", onHand = 5, isArchived = archived))))
        return store
    }

    private fun archiveOrRestore(activity: InventoryActivity, button: String, promptPrefix: String, confirmLabel: String): AlertDialog {
        val b = findButton(activity.window.decorView, button)
        assertNotNull("$button button missing", b)
        b!!.performClick()
        ShadowLooper.idleMainLooper()
        val prompt = ShadowDialog.getShownDialogs().filterIsInstance<AlertDialog>()
            .lastOrNull { it.isShowing && dialogText(it).any { t -> t.startsWith(promptPrefix) } }
        assertNotNull("$promptPrefix prompt missing", prompt)
        prompt!!.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val confirm = shownDialog("Confirm product change")
        assertNotNull("named-approver confirmation missing for $button", confirm)
        assertTrue(dialogText(confirm!!).any { it.contains("Approver: user aaaaaaaa") })
        assertTrue(dialogText(confirm).any { it.contains("approving your own change") })
        assertEquals(confirmLabel, confirm.getButton(AlertDialog.BUTTON_POSITIVE).text.toString())
        return confirm
    }

    @Test fun archiveAndRestoreByNamedApproverSucceedAndRecordAudit() {
        signInNamed("manager")
        val store = seedProduct()
        val activity = launch(FakeTransport(hitBody))

        val confirmArchive = archiveOrRestore(activity, "ARCHIVE", "Archive Archive Me?", "Confirm and Archive")
        assertFalse(store.load().products.single().isArchived)
        assertTrue(store.load().productChangeAudit.isEmpty())
        confirmArchive.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        var after = store.load()
        assertTrue(after.products.single().isArchived)
        assertEquals(5, after.products.single().onHand)
        var audit = after.productChangeAudit.single()
        assertEquals("archive", audit.action)
        assertEquals(userA, audit.approverUserId)
        assertEquals(tenantA, audit.tenantId)
        assertTrue(audit.selfApproved)

        findButton(activity.window.decorView, "SHOW ARCHIVED PRODUCTS")!!.performClick()
        ShadowLooper.idleMainLooper()
        val confirmRestore = archiveOrRestore(activity, "RESTORE", "Restore Archive Me?", "Confirm and Restore")
        confirmRestore.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        after = store.load()
        assertFalse(after.products.single().isArchived)
        assertEquals(listOf("archive", "restore"), after.productChangeAudit.map { it.action })
        assertTrue(after.productChangeAudit.all { it.approverUserId == userA })
        assertEquals(after, store.load())
    }

    @Test fun archiveAndRestoreAreBlockedOfflineWithNoWrite() {
        ActiveTenantSession.clear()
        val store = seedProduct()
        val activity = launch(FakeTransport(hitBody))
        val before = store.load()
        val rawBefore = savedRaw()
        findButton(activity.window.decorView, "ARCHIVE")!!.performClick()
        ShadowLooper.idleMainLooper()
        ShadowDialog.getShownDialogs().filterIsInstance<AlertDialog>()
            .last { it.isShowing && dialogText(it).any { t -> t.startsWith("Archive Archive Me?") } }
            .getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val blocked = shownDialog("Product change not saved")
        assertNotNull("offline explanation not shown", blocked)
        assertTrue(dialogText(blocked!!).any { it.contains(NamedApproverGate.OFFLINE_MESSAGE) })
        assertNull(shownDialog("Confirm product change"))
        assertNoWrites(before, rawBefore, activity)

        // Restore of an archived product is blocked offline too.
        store.save(before.copy(products = before.products.map { it.copy(isArchived = true) }))
        val archivedState = store.load()
        val archivedRaw = savedRaw()
        val archivedActivity = launch(FakeTransport(hitBody)) // reload the saved archived product
        findButton(archivedActivity.window.decorView, "SHOW ARCHIVED PRODUCTS")!!.performClick()
        ShadowLooper.idleMainLooper()
        findButton(archivedActivity.window.decorView, "RESTORE")!!.performClick()
        ShadowLooper.idleMainLooper()
        ShadowDialog.getShownDialogs().filterIsInstance<AlertDialog>()
            .last { it.isShowing && dialogText(it).any { t -> t.startsWith("Restore Archive Me?") } }
            .getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        assertNotNull(shownDialog("Product change not saved"))
        assertEquals(archivedState, store.load())
        assertEquals(archivedRaw, savedRaw())
        assertTrue(store.load().products.single().isArchived)
    }

    @Test fun switchingBusinessBetweenSaveAndConfirmBlocksTheSaveWithNoWrite() {
        signInNamed()
        val activity = launch(FakeTransport(hitBody))
        val before = AndroidInventoryStore(activity).load()
        val rawBefore = savedRaw()
        findButton(activity.window.decorView, "＋  ADD PRODUCT")!!.performClick()
        ShadowLooper.idleMainLooper()
        val editor = shownDialog("Add product")!!
        val fields = allViews(editor.window!!.decorView).filterIsInstance<EditText>()
        fields[0].setText("Switch Soda")
        fields[1].setText("SW-1")
        fields[3].setText("Shelf A")
        editor.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val confirm = shownDialog("Confirm product change")!!
        // Same signed-in person switches to another business before confirming.
        ActiveTenantSession.select(userA, TenantMembership(tenantId = tenantB, role = "staff", active = true))
        confirm.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        val blocked = shownDialog("Product change not saved")
        assertNotNull("business-changed explanation not shown", blocked)
        assertTrue(dialogText(blocked!!).any { it.contains("selected business changed") })
        assertNoWrites(before, rawBefore, activity)
    }

    @Test fun switchingBusinessBetweenArchiveAndConfirmBlocksWithNoWrite() {
        signInNamed()
        val store = seedProduct()
        val activity = launch(FakeTransport(hitBody))
        val before = store.load()
        val rawBefore = savedRaw()
        val confirm = archiveOrRestore(activity, "ARCHIVE", "Archive Archive Me?", "Confirm and Archive")
        ActiveTenantSession.select(userA, TenantMembership(tenantId = tenantB, role = "staff", active = true))
        confirm.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        ShadowLooper.idleMainLooper()
        assertTrue(dialogText(shownDialog("Product change not saved")!!).any { it.contains("selected business changed") })
        assertNoWrites(before, rawBefore, activity)
        assertFalse(store.load().products.single().isArchived)
    }
}
