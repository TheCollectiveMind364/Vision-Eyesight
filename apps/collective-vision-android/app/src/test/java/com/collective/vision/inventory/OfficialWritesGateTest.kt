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
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowDialog
import org.robolectric.shadows.ShadowLooper
import java.io.File

/**
 * Privacy Guardian items 3 and 4 (2026-12-16): validated-network offline check and the
 * named-approver gate for stock movements, reversals, manager decisions and thresholds.
 * Drives the real InventoryActivity with Robolectric. JVM tests; not run on device.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class OfficialWritesGateTest {
    private val userA = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
    private val tenantA = "11111111-1111-4111-8111-111111111111"
    private var online = true

    @Before fun setUp() {
        RuntimeEnvironment.getApplication().getSharedPreferences("collective_inventory", Context.MODE_PRIVATE).edit().clear().commit()
        ActiveTenantSession.clear()
        online = true
        TestAndroidKeyStore.install()
    }

    @After fun tearDown() = ActiveTenantSession.clear()

    private fun signIn(role: String) =
        ActiveTenantSession.select(userA, TenantMembership(tenantId = tenantA, role = role, active = true))

    private fun store() = AndroidInventoryStore(RuntimeEnvironment.getApplication())

    private fun seed(pending: Boolean = false, movements: Boolean = false): InventoryState {
        val product = InventoryProduct(id = "p1", name = "Gate Soda", sku = "GATE-1", location = "A", onHand = 10)
        var s = InventoryState(products = listOf(product))
        if (movements) {
            s = (confirmInventoryChange(
                s, InventoryChangeRequest("p1", InventoryOperation.RECEIVE, 2, 10, "A", "seed"), true,
                "seed-movement", userA, InventorySource.MANUAL, 1L,
            ) as InventoryResult.Success).state
        }
        if (pending) {
            s = (submitInventoryChange(
                s, InventoryChangeRequest("p1", InventoryOperation.SET_ON_HAND, 40, s.products.single().onHand, "A", "big change"), true,
                "pending-1", "m-pending", userA, InventorySource.MANUAL, 2L,
            ) as InventorySubmissionResult.Pending).state
        }
        store().save(s)
        return s
    }

    private fun launch(): InventoryActivity {
        val c = Robolectric.buildActivity(InventoryActivity::class.java)
        c.get().networkStatusForTests = NetworkStatus { online }
        return c.setup().get()
    }

    private fun allViews(root: View): List<View> {
        val out = mutableListOf(root)
        if (root is ViewGroup) for (i in 0 until root.childCount) out += allViews(root.getChildAt(i))
        return out
    }

    private fun findButton(root: View, text: String) =
        allViews(root).filterIsInstance<Button>().firstOrNull { it.text.toString() == text }

    private fun texts(d: AlertDialog) = allViews(d.window!!.decorView).filterIsInstance<TextView>().map { it.text.toString() }

    private fun dialogs() = ShadowDialog.getShownDialogs().filterIsInstance<AlertDialog>().filter { it.isShowing }

    private fun dialogWithTitlePrefix(prefix: String): AlertDialog? =
        dialogs().lastOrNull { d -> texts(d).any { it.startsWith(prefix) } }

    private fun click(d: AlertDialog, which: Int) {
        d.getButton(which).performClick()
        ShadowLooper.idleMainLooper()
    }

    private fun tap(activity: InventoryActivity, text: String) {
        val b = findButton(activity.window.decorView, text)
        assertNotNull("$text missing", b)
        b!!.performClick()
        ShadowLooper.idleMainLooper()
    }

    private fun blockedMessage(): String? = dialogWithTitlePrefix("Product change not saved")?.let { texts(it).joinToString("\n") }

    private fun stockChange(activity: InventoryActivity, qty: String = "12") {
        tap(activity, "STOCK")
        val editor = dialogWithTitlePrefix("Update Gate Soda")!!
        val fields = allViews(editor.window!!.decorView).filterIsInstance<EditText>()
        fields[0].setText(qty)
        fields[1].setText("count correction")
        click(editor, AlertDialog.BUTTON_POSITIVE) // Review
    }

    @Test fun stockMovementByNamedPersonOnlineSavesAndRecordsAudit() {
        signIn("staff")
        val before = seed()
        val activity = launch()
        stockChange(activity, "11")
        val confirm = dialogWithTitlePrefix("Confirm stock change")
        assertNotNull("named confirmation missing", confirm)
        assertTrue(texts(confirm!!).any { it.contains("Approver:") && it.contains("approving your own change") })
        assertEquals(before, store().load())
        click(confirm, AlertDialog.BUTTON_POSITIVE)
        val after = store().load()
        assertEquals(11, after.products.single().onHand)
        assertEquals(userA, after.movements.single().actorId)
        assertEquals("stock-change", after.productChangeAudit.single().action)
        assertEquals(tenantA, after.productChangeAudit.single().tenantId)
    }

    @Test fun stockMovementSignedInWithoutNetworkIsBlockedWithOfflineMessageAndNoWrite() {
        signIn("staff")
        val before = seed()
        online = false
        val activity = launch()
        stockChange(activity, "11")
        assertNull(dialogWithTitlePrefix("Confirm stock change"))
        assertTrue(blockedMessage()!!.contains("Offline: official changes are paused"))
        assertEquals(before, store().load())
    }

    @Test fun stockMovementNotSignedInWithNetworkIsBlockedAndNoWrite() {
        ActiveTenantSession.clear()
        val before = seed()
        val activity = launch()
        stockChange(activity, "11")
        assertTrue(blockedMessage()!!.contains("Offline: official changes are paused"))
        assertEquals(before, store().load())
    }

    private fun addProduct(activity: InventoryActivity) {
        tap(activity, "＋  ADD PRODUCT")
        val editor = dialogWithTitlePrefix("Add product")!!
        val fields = allViews(editor.window!!.decorView).filterIsInstance<EditText>()
        fields[0].setText("Net Soda")
        fields[1].setText("NET-1")
        fields[3].setText("Shelf A")
        click(editor, AlertDialog.BUTTON_POSITIVE)
    }

    @Test fun addProductSignedInWithoutNetworkIsBlockedWithExactOfflineMessage() {
        signIn("staff")
        val activity = launch()
        val before = store().load()
        online = false
        addProduct(activity)
        assertNull(dialogWithTitlePrefix("Confirm product change"))
        assertEquals(true, blockedMessage()?.contains("Offline: official changes are paused"))
        assertEquals(before, store().load())
    }

    @Test fun addProductSignedInWithValidatedNetworkIsAllowed() {
        signIn("staff")
        val activity = launch()
        addProduct(activity)
        val confirm = dialogWithTitlePrefix("Confirm product change")
        assertNotNull(confirm)
        click(confirm!!, AlertDialog.BUTTON_POSITIVE)
        assertEquals("Net Soda", store().load().products.single().name)
    }

    @Test fun addProductNotSignedInWithValidatedNetworkIsBlocked() {
        val activity = launch()
        val before = store().load()
        addProduct(activity)
        assertNull(dialogWithTitlePrefix("Confirm product change"))
        assertTrue(blockedMessage()!!.contains("Offline: official changes are paused"))
        assertEquals(before, store().load())
    }

    private fun openReversal(activity: InventoryActivity) {
        tap(activity, "VIEW STOCK HISTORY")
        val history = dialogWithTitlePrefix("Stock history")!!
        history.listView.performItemClick(null, 0, 0)
        ShadowLooper.idleMainLooper()
        val details = dialogWithTitlePrefix("Movement details")!!
        click(details, AlertDialog.BUTTON_NEUTRAL) // REVERSE
        val prompt = dialogWithTitlePrefix("Reverse stock movement?")!!
        allViews(prompt.window!!.decorView).filterIsInstance<EditText>().first().setText("wrong count")
        click(prompt, AlertDialog.BUTTON_POSITIVE) // Review reversal
    }

    @Test fun reversalByManagerOrOwnerIsAllowedAndAudited() {
        for (role in listOf("manager", "owner")) {
            setUp()
            signIn(role)
            seed(movements = true)
            val activity = launch()
            openReversal(activity)
            val confirm = dialogWithTitlePrefix("Confirm reversal")
            assertNotNull("$role: reversal confirmation missing", confirm)
            click(confirm!!, AlertDialog.BUTTON_POSITIVE)
            val after = store().load()
            assertEquals(role, 2, after.movements.size)
            assertEquals(userA, after.movements.last().actorId)
            assertEquals("reversal", after.productChangeAudit.single().action)
        }
    }

    @Test fun reversalByNamedStaffIsBlockedWithExplanationAndNoWrite() {
        signIn("staff")
        val before = seed(movements = true)
        val activity = launch()
        openReversal(activity)
        assertNull(dialogWithTitlePrefix("Confirm reversal"))
        assertTrue(blockedMessage()!!.contains("Only a manager or owner can reverse"))
        assertEquals(before, store().load())
    }

    @Test fun reversalIsBlockedOfflineWithNoWrite() {
        signIn("manager")
        val before = seed(movements = true)
        online = false
        val activity = launch()
        openReversal(activity)
        assertTrue(blockedMessage()!!.contains("Offline: official changes are paused"))
        assertEquals(before, store().load())
    }

    private fun changeThreshold(activity: InventoryActivity) {
        tap(activity, "APPROVAL THRESHOLDS")
        val d = dialogWithTitlePrefix("Management approval thresholds")!!
        val fields = allViews(d.window!!.decorView).filterIsInstance<EditText>()
        fields[0].setText("5")
        fields[1].setText("10")
        click(d, AlertDialog.BUTTON_POSITIVE)
    }

    @Test fun thresholdChangeByManagerIsConfirmedAndAudited() {
        signIn("manager")
        val activity = launch()
        changeThreshold(activity)
        val confirm = dialogWithTitlePrefix("Confirm product change")
        assertNotNull(confirm)
        assertEquals(10, store().load().approvalPolicy.absoluteThreshold)
        click(confirm!!, AlertDialog.BUTTON_POSITIVE)
        val after = store().load()
        assertEquals(5, after.approvalPolicy.absoluteThreshold)
        assertEquals("approval-threshold", after.productChangeAudit.single().action)
    }

    @Test fun thresholdChangeByStaffOrOfflineIsBlockedWithNoWrite() {
        signIn("staff")
        var activity = launch()
        val before = store().load()
        changeThreshold(activity)
        assertTrue(blockedMessage()!!.contains("Only a manager or owner"))
        assertEquals(before, store().load())

        ActiveTenantSession.clear()
        signIn("owner")
        online = false
        activity = launch()
        changeThreshold(activity)
        assertTrue(blockedMessage()!!.contains("Offline: official changes are paused"))
        assertEquals(before, store().load())
    }

    private fun decidePending(activity: InventoryActivity, pin: String): Boolean {
        tap(activity, "MANAGEMENT APPROVALS (" + store().load().pendingApprovals.size + ")")
        val list = dialogWithTitlePrefix("Pending management approvals") ?: return false
        list.listView.performItemClick(null, 0, 0)
        ShadowLooper.idleMainLooper()
        val d = dialogWithTitlePrefix("Verify manager decision") ?: return false
        val fields = allViews(d.window!!.decorView).filterIsInstance<EditText>()
        fields[0].setText(pin)
        fields[1].setText("checked")
        click(d, AlertDialog.BUTTON_POSITIVE) // Approve
        return true
    }

    private fun enrollPin(): Boolean =
        runCatching { ManagerPinVault(RuntimeEnvironment.getApplication()).enroll("pin-label", "123456".toCharArray()) }.isSuccess

    @Test fun managerDecisionRequiresNamedManagerOnlineAndRecordsNamedApprover() {
        assertTrue("PIN enrollment under test keystore", enrollPin())
        signIn("manager")
        seed(pending = true)
        val activity = launch()
        assertTrue(decidePending(activity, "123456"))
        val after = store().load()
        assertTrue(after.pendingApprovals.isEmpty())
        assertEquals(40, after.products.single().onHand)
        assertEquals(userA, after.approvalHistory.single().decidedBy)
        assertEquals("approval-approved", after.productChangeAudit.single().action)

        // Offline: the PIN path cannot make an official write.
        setUp()
        signIn("manager")
        val before = seed(pending = true)
        online = false
        val offlineActivity = launch()
        decidePending(offlineActivity, "123456")
        assertTrue(blockedMessage()!!.contains("Offline: official changes are paused"))
        assertEquals(before, store().load())
        assertEquals(1, store().load().pendingApprovals.size)
    }

    @Test fun managerDecisionByNamedStaffIsBlocked() {
        assertTrue("PIN enrollment under test keystore", enrollPin())
        signIn("staff")
        val before = seed(pending = true)
        val activity = launch()
        decidePending(activity, "123456")
        assertTrue(blockedMessage()!!.contains("Only a manager or owner"))
        assertEquals(before, store().load())
    }

    @Test fun localDeviceUserIsNeverUsedForAnyOfficialWritePath() {
        val roots = listOf(File("src/main/java"), File("app/src/main/java"))
        val root = roots.first { it.isDirectory }
        val hits = root.walkTopDown().filter { it.isFile && it.extension == "kt" }.flatMap { f ->
            f.readLines().mapIndexedNotNull { i, line ->
                val code = line.substringBefore("//").trim()
                if (code.startsWith("*") || code.startsWith("/*")) return@mapIndexedNotNull null
                if (code.contains("\"local-device-user\"") && f.name != "NamedApproverGate.kt") f.name + ":" + (i + 1) else null
            }
        }.toList()
        assertTrue("local-device-user literal in main source: $hits", hits.isEmpty())
        val activity = File(root, "com/collective/vision/InventoryActivity.kt").readText()
        assertFalse(activity.contains("actorId = \"local-device-user\""))
    }
}

/**
 * In-memory stand-in for the AndroidKeyStore provider so the manager PIN vault can enroll and verify
 * under Robolectric (the real provider is device-only). Test-only; production code is unchanged.
 */
object TestAndroidKeyStore {
    val keys = java.util.concurrent.ConcurrentHashMap<String, java.security.Key>()
    private var installed = false

    @Synchronized fun install() {
        if (installed) return
        java.security.Security.addProvider(object : java.security.Provider("AndroidKeyStore", 1.0, "test") {
            init {
                put("KeyStore.AndroidKeyStore", Ks::class.java.name)
                put("KeyGenerator.AES", Kg::class.java.name)
            }
        })
        installed = true
    }

    class Kg : javax.crypto.KeyGeneratorSpi() {
        private var alias: String? = null
        override fun engineInit(random: java.security.SecureRandom?) {}
        override fun engineInit(params: java.security.spec.AlgorithmParameterSpec?, random: java.security.SecureRandom?) {
            alias = (params as? android.security.keystore.KeyGenParameterSpec)?.keystoreAlias
        }
        override fun engineInit(keysize: Int, random: java.security.SecureRandom?) {}
        override fun engineGenerateKey(): javax.crypto.SecretKey {
            val k = javax.crypto.KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()
            alias?.let { keys[it] = k }
            return k
        }
    }

    class Ks : java.security.KeyStoreSpi() {
        override fun engineGetKey(alias: String, password: CharArray?) = keys[alias]
        override fun engineGetCertificateChain(alias: String): Array<java.security.cert.Certificate>? = null
        override fun engineGetCertificate(alias: String): java.security.cert.Certificate? = null
        override fun engineGetCreationDate(alias: String) = java.util.Date()
        override fun engineSetKeyEntry(alias: String, key: java.security.Key, password: CharArray?, chain: Array<java.security.cert.Certificate>?) { keys[alias] = key }
        override fun engineSetKeyEntry(alias: String, key: ByteArray, chain: Array<java.security.cert.Certificate>?) {}
        override fun engineSetCertificateEntry(alias: String, cert: java.security.cert.Certificate?) {}
        override fun engineDeleteEntry(alias: String) { keys.remove(alias) }
        override fun engineAliases(): java.util.Enumeration<String> = java.util.Collections.enumeration(keys.keys)
        override fun engineContainsAlias(alias: String) = keys.containsKey(alias)
        override fun engineSize() = keys.size
        override fun engineIsKeyEntry(alias: String) = keys.containsKey(alias)
        override fun engineIsCertificateEntry(alias: String) = false
        override fun engineGetCertificateAlias(cert: java.security.cert.Certificate?) = null
        override fun engineStore(stream: java.io.OutputStream?, password: CharArray?) {}
        override fun engineLoad(stream: java.io.InputStream?, password: CharArray?) {}
    }
}
