package com.collective.vision.inventory

import com.collective.vision.auth.TenantMembership
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files

/**
 * Fixtures are local to this test. Smith's seed file is not read or changed.
 */
class TenantBoundCatalogTest {
    private val tenantA = "11111111-1111-4111-8111-111111111111"
    private val tenantB = "22222222-2222-4222-8222-222222222222"
    private val user = "33333333-3333-4333-8333-333333333333"
    private val soda = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1"
    private val cola = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2"
    private val water = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa3"
    private val cheese = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa4"
    private val butter = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa5"

    @Test fun oneCaptureCannotConfirmItselfEvenAcrossFormats() {
        val samples = com.collective.vision.counter.RepeatedCode()
        for (code in listOf("200000000011", "0200000000011", "00200000000011")) {
            assertFalse(samples.read(code, 500))
        }
        assertTrue(samples.read("0200000000011", 1350))
    }

    @Test fun onePackageAcrossDecoderFormats() {
        val bottle = CatalogProduct(soda, "River Pear", "P", "200000000011")
        val pack = CatalogProduct(cola, "River Pear Six Pack", "P6", "200000000028")
        val rows = listOf(bottle, pack)
        assertEquals(soda, uniqueBarcodeOrSku(rows, "0200000000011"))
        assertEquals(cola, uniqueBarcodeOrSku(rows, "00200000000028"))
        assertNull(uniqueBarcodeOrSku(rows, "0200000000011", false))
        assertNull(uniqueBarcodeOrSku(rows, "20000000001"))
        assertNull(uniqueBarcodeOrSku(rows, "0200000000012"))
        val collision = pack.copy(sku = "0200000000011")
        assertNull(uniqueBarcodeOrSku(listOf(bottle, collision), collision.sku))
        assertNull(uniqueBarcodeOrSku(listOf(collision), "200000000011"))
        assertNull(uniqueBarcodeOrSku(listOf(bottle, collision.copy(barcode = "00200000000011")), "200000000011"))
    }

    @Test
    fun interruptedViewRequiresTwoNewReadings() {
        for (gap in listOf(null, "0200000000012", "0200000000028", "20000000001")) {
            val samples = com.collective.vision.counter.RepeatedCode()
            assertFalse(samples.read("0200000000011", 0))
            assertFalse(samples.read(gap, 500))
            assertFalse(samples.read("0200000000011", 1000))
            assertTrue(samples.read("0200000000011", 1500))
        }
    }

    @Test
    fun nilContextRefusesAndOpensNoDirectory() {
        val bytes = MemoryTenantInventoryBytes()
        bytes.files[path(tenantA)] = catalog(soda, "Test Soda", "SODA-1", "111").toByteArray()
        val catalog = FileTenantBoundCatalog(bytes)

        val barcode = catalog.matchBarcode("111", tenantA, null)
        val labels = catalog.matchLabelLines(listOf("Test Soda"), tenantA, null)
        val names = catalog.productLabels(tenantA, null)

        assertTrue(barcode.refused)
        assertNull(barcode.productId)
        assertTrue(labels.refused)
        assertTrue(labels.candidates.isEmpty())
        assertTrue(names.isEmpty())
        assertTrue(bytes.openedPaths.isEmpty())
        assertFalse(bytes.files.getValue(path(tenantA)).isEmpty())
    }

    @Test
    fun mismatchedTenantRefusesAndDoesNotReturnTheOtherBusiness() {
        val bytes = MemoryTenantInventoryBytes()
        bytes.files[path(tenantA)] = catalog(soda, "Test Soda", "SODA-1", "111").toByteArray()
        val catalog = FileTenantBoundCatalog(bytes)

        val result = catalog.matchBarcode("111", tenantA, context(tenantB))

        assertTrue(result.refused)
        assertNull(result.productId)
        assertTrue(bytes.openedPaths.isEmpty())
    }

    @Test
    fun refusalDoesNotCreateABusinessDirectory() {
        val root = Files.createTempDirectory("inv14-refused").toFile()
        val catalog = FileTenantBoundCatalog(RootedTenantInventoryBytes(root))

        val result = catalog.matchBarcode("111", tenantA, null)

        assertTrue(result.refused)
        assertFalse(File(root, "Shops").exists())
    }

    @Test
    fun matchReadsOnlyTheSelectedBusinessDirectory() {
        val bytes = MemoryTenantInventoryBytes()
        bytes.files[path(tenantA)] = catalog(soda, "Test Soda", "SODA-1", "111").toByteArray()
        bytes.files[path(tenantB)] = catalog(cola, "Other Soda", "SODA-1", "111").toByteArray()
        bytes.files["collective-inventory.json"] = catalog(water, "Global Soda", "GLOBAL", "111").toByteArray()
        val catalog = FileTenantBoundCatalog(bytes)

        val inA = catalog.matchBarcode("111", tenantA, context(tenantA))
        val inB = catalog.matchBarcode("111", tenantB, context(tenantB))
        val globalLookup = catalog.matchBarcode("GLOBAL", tenantA, context(tenantA))

        assertEquals(soda, inA.productId)
        assertFalse(inA.refused)
        assertEquals(cola, inB.productId)
        assertNull(globalLookup.productId)
        assertEquals(listOf(path(tenantA), path(tenantB), path(tenantA)), bytes.openedPaths)
        assertTrue(bytes.openedPaths.none { it == "collective-inventory.json" || it.contains("..") })
    }

    @Test
    fun rootedReaderNeverOpensTheLegacyGlobalFile() {
        val root = Files.createTempDirectory("inv14-root").toFile()
        File(root, "collective-inventory.json").writeText(catalog(water, "Global Soda", "GLOBAL", "999"))
        val business = File(root, path(tenantA))
        business.parentFile.mkdirs()
        business.writeText(catalog(soda, "Test Soda", "SODA-1", "111"))
        val bytes = RootedTenantInventoryBytes(root)
        val catalog = FileTenantBoundCatalog(bytes)

        val hit = catalog.matchBarcode("111", tenantA, context(tenantA))
        val missedGlobal = catalog.matchBarcode("999", tenantA, context(tenantA))
        bytes.readIfPresent("../collective-inventory.json")
        bytes.readIfPresent("collective-inventory.json")

        assertEquals(soda, hit.productId)
        assertNull(missedGlobal.productId)
        assertEquals(listOf(path(tenantA), path(tenantA)), bytes.openedPaths)
        assertTrue(bytes.rejectedPaths.contains("collective-inventory.json"))
        assertFalse(File(root, "Shops/practice").exists())
    }

    @Test
    fun uniqueBarcodeOrSkuMatchesAndTwoHitsDoNot() {
        val bytes = MemoryTenantInventoryBytes()
        bytes.files[path(tenantA)] = """
            {"products":[
              {"id":"$soda","name":"Test Soda","sku":"SODA-1","barcode":"111"},
              {"id":"$cola","name":"Cola","sku":"COLA-1","barcode":"222"},
              {"id":"$water","name":"Water","sku":"WATER-1","barcode":"  "}
            ]}
        """.trimIndent().toByteArray()
        val catalog = FileTenantBoundCatalog(bytes)
        val context = context(tenantA)

        assertEquals(soda, catalog.matchBarcode(" 111 ", tenantA, context).productId)
        assertEquals(cola, catalog.matchBarcode("cola-1", tenantA, context).productId)
        val both = catalog.matchBarcode("111", tenantA, context(tenantA))
        bytes.files[path(tenantA)] = """
            {"products":[
              {"id":"$soda","name":"Test Soda","sku":"SHARED","barcode":"111"},
              {"id":"$cola","name":"Cola","sku":"111","barcode":"222"}
            ]}
        """.trimIndent().toByteArray()
        val ambiguous = catalog.matchBarcode("111", tenantA, context)
        assertFalse(both.refused)
        assertNull(ambiguous.productId)
        assertFalse(ambiguous.refused)
    }

    @Test
    fun labelLinesAreRankedAndNeverCertain() {
        val bytes = MemoryTenantInventoryBytes()
        bytes.files[path(tenantA)] = """
            {"products":[
              {"id":"$cheese","name":"Kroger Cheese","sku":"KRO-CHEESE","barcode":null},
              {"id":"$butter","name":"Kroger Butter","sku":"KRO-BUTTER","barcode":null},
              {"id":"$water","name":"Sparkling Water","sku":"WATER-1","barcode":null},
              {"id":"$soda","name":"Archived Soda","sku":"OLD","barcode":"111","isArchived":true}
            ]}
        """.trimIndent().toByteArray()
        val catalog = FileTenantBoundCatalog(bytes)
        val context = context(tenantA)

        val empty = catalog.matchLabelLines(emptyList(), tenantA, context)
        assertFalse(empty.refused)
        assertTrue(empty.candidates.isEmpty())

        val water = catalog.matchLabelLines(listOf("Sparkling Water"), tenantA, context)
        assertEquals(listOf(this.water), water.candidates.map { it.productId })
        assertTrue(water.candidates.all { it.score < 1.0 })

        val kroger = catalog.matchLabelLines(listOf("Kroger"), tenantA, context)
        assertEquals(listOf(cheese, butter), kroger.candidates.map { it.productId })
        assertTrue(kroger.candidates.all { it.score in LABEL_SCORE_FLOOR..0.95 })

        assertNull(catalog.matchBarcode("111", tenantA, context).productId)
        assertTrue(bytes.openedPaths.all { it == path(tenantA) })
    }

    @Test
    fun invalidTenantIdAndPracticePathAreRejected() {
        assertNull(BusinessCatalogPath.inventoryRelativePath("NOT-A-UUID"))
        // tenantA has no letters, so uppercase() returns it unchanged. Use an id with hex letters.
        assertNull(BusinessCatalogPath.inventoryRelativePath(soda.uppercase()))
        assertFalse(BusinessCatalogPath.isBusinessInventoryFile("collective-inventory.json"))
        assertFalse(BusinessCatalogPath.isBusinessInventoryFile("Shops/practice/collective-inventory.json"))
        assertFalse(BusinessCatalogPath.isBusinessInventoryFile("Shops/business-$tenantA/../collective-inventory.json"))
        assertTrue(BusinessCatalogPath.isBusinessInventoryFile(path(tenantA)))
        assertNull(tenantContext(user, TenantMembership(tenantA, "clerk", true, "Shop")))
        assertEquals(tenantA, tenantContext(user, TenantMembership(tenantA.uppercase(), "owner", true, "Shop"))?.tenantId)
    }

    private fun context(tenantId: String) = TenantContext(user, tenantId, TenantRole.STAFF)

    private fun path(tenantId: String) = checkNotNull(BusinessCatalogPath.inventoryRelativePath(tenantId))

    private fun catalog(id: String, name: String, sku: String, barcode: String) =
        """{"products":[{"id":"$id","name":"$name","sku":"$sku","barcode":"$barcode","location":"A","onHand":4}]}"""
}