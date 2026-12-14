package com.collective.vision.inventory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Synthetic fixtures only. Smith's seed is not read or changed, no file is written,
 * and no image is involved: the review model only sees decoded text.
 */
class IdentificationReviewModelTest {
    private val tenantA = "11111111-1111-4111-8111-111111111111"
    private val tenantB = "22222222-2222-4222-8222-222222222222"
    private val user = "33333333-3333-4333-8333-333333333333"
    private val soda = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1"
    private val sodaZero = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2"
    private val water = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa3"
    private val context = TenantContext(user, tenantA, TenantRole.STAFF)

    private fun model(bytes: MemoryTenantInventoryBytes = fixture()) =
        IdentificationReviewModel(FileTenantBoundCatalog(bytes))

    private fun fixture(): MemoryTenantInventoryBytes = MemoryTenantInventoryBytes().apply {
        files[path(tenantA)] = """
            {"products":[
              {"id":"$soda","name":"Test Soda","sku":"SODA-1","barcode":"111","location":"A","onHand":4},
              {"id":"$sodaZero","name":"Test Soda Zero","sku":"SODA-0","barcode":"222","location":"A","onHand":2},
              {"id":"$water","name":"Sparkling Water","sku":"WATER-1","barcode":"333","location":"B","onHand":9}
            ]}
        """.trimIndent().toByteArray()
        files[path(tenantB)] = """
            {"products":[{"id":"bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1","name":"Other Shop Soda","sku":"OTHER-1","barcode":"999","location":"Z","onHand":1}]}
        """.trimIndent().toByteArray()
    }

    private fun path(tenantId: String) = checkNotNull(BusinessCatalogPath.inventoryRelativePath(tenantId))

    private fun line(text: String) = IdentificationTextLine(text, 0.1, 0.2, 0.5, 0.08)

    @Test
    fun uniqueBarcodeNamesTheProductAndShowsOnlyClose() {
        val model = model()
        val result = model.acceptScannedBarcode(" 111 ", "ean13", context)

        assertEquals(IdentificationStatus.MATCHED, result?.status)
        assertEquals(soda, model.selectedProductId)
        assertEquals("Test Soda", model.consumeSearchSuggestion())
        assertNull(model.consumeSearchSuggestion())
        val presentation = checkNotNull(model.presentation())
        assertEquals("Barcode match", presentation.title)
        assertEquals(listOf(ReviewChoice("Close", null)), presentation.choices)
        assertNull(model.error)
    }

    @Test
    fun ocrShowsRankedCandidatesThenAManualFallback() {
        val model = model()
        val result = model.acceptStillPhotoLabel(listOf(line("Test Soda Zero")), ocrFailed = false, context = context)

        assertEquals(IdentificationMethod.OCR, result.method)
        assertEquals(IdentificationStatus.AMBIGUOUS, result.status)
        assertTrue(result.requiresHumanSelection)
        val scores = result.rankedCandidates.map { it.score }
        assertEquals(scores.sortedDescending(), scores)
        assertTrue(scores.all { it < 1.0 })
        assertEquals(sodaZero, result.candidateProductIds.first())

        val choices = checkNotNull(model.presentation()).choices
        assertEquals("Choose a product", model.presentation()?.title)
        assertEquals(result.candidateProductIds, choices.dropLast(1).map { it.productId })
        assertTrue(choices.first().title.startsWith("Use Test Soda Zero"))
        assertNull(choices.last().productId)
        assertTrue(choices.last().title.contains("search manually"))
        assertNull(model.selectedProductId)
    }

    @Test
    fun personPicksACandidateAndTheResultStaysASuggestion() {
        val model = model()
        model.acceptStillPhotoLabel(listOf(line("Test Soda Zero")), ocrFailed = false, context = context)

        assertTrue(model.pick(sodaZero))
        assertEquals(IdentificationPick.Picked(sodaZero), model.choice)
        assertEquals(IdentificationStatus.AMBIGUOUS, model.identification?.status)
        assertEquals(sodaZero, model.selectedProductId)
        assertEquals("Test Soda Zero", model.consumeSearchSuggestion())
        assertTrue(model.confirmation!!.contains("Stock is unchanged"))
    }

    @Test
    fun pickOutsideTheCandidateListIsIgnored() {
        val model = model()
        model.acceptStillPhotoLabel(listOf(line("Sparkling Water")), ocrFailed = false, context = context)

        assertFalse(model.pick("bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1"))
        assertEquals(IdentificationPick.Pending, model.choice)
        assertNull(model.selectedProductId)
    }

    @Test
    fun barcodeMatchCannotBeOverriddenByAPick() {
        val model = model()
        model.acceptScannedBarcode("111", "ean13", context)

        assertFalse(model.pick(water))
        assertEquals(soda, model.selectedProductId)
    }

    @Test
    fun rejectClearsTheSelectionAndKeepsManualSearch() {
        val model = model()
        model.acceptStillPhotoLabel(listOf(line("Test Soda")), ocrFailed = false, context = context)
        model.pick(soda)
        model.consumeSearchSuggestion()

        model.reject()

        assertEquals(IdentificationPick.Rejected, model.choice)
        assertNull(model.selectedProductId)
        assertNull(model.consumeSearchSuggestion())
        assertTrue(model.confirmation!!.contains("manually"))
        assertTrue(model.isShowing)

        model.dismiss()
        assertFalse(model.isShowing)
        assertNull(model.presentation())
    }

    @Test
    fun noBusinessSelectedRefusesAndOffersManualSearch() {
        val bytes = fixture()
        val model = model(bytes)
        model.acceptScannedBarcode("111", "ean13", null)

        assertEquals(IdentificationStatus.UNAVAILABLE, model.identification?.status)
        assertEquals(IdentificationCopy.REFUSED, model.error)
        assertEquals("111", model.consumeSearchSuggestion())
        assertTrue(model.names.isEmpty())
        assertTrue(model.identification!!.candidateProductIds.isEmpty())
        assertEquals(listOf(ReviewChoice("Search manually", null)), model.presentation()?.choices)
        assertTrue(bytes.openedPaths.isEmpty())
    }

    @Test
    fun anotherBusinessBarcodeIsNotFound() {
        val bytes = fixture()
        val model = model(bytes)
        model.acceptScannedBarcode("999", "ean13", context)

        assertEquals(IdentificationStatus.UNMATCHED, model.identification?.status)
        assertTrue(model.identification!!.candidateProductIds.isEmpty())
        assertFalse(model.names.containsKey("bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1"))
        assertTrue(bytes.openedPaths.all { it == path(tenantA) })
    }

    @Test
    fun ocrFailureAndEmptyTextLeaveManualFallback() {
        val model = model()
        model.acceptStillPhotoLabel(null, ocrFailed = true, context = context)
        assertEquals(IdentificationStatus.UNAVAILABLE, model.identification?.status)
        assertEquals(IdentificationCopy.OCR_FAILED, model.error)
        assertEquals(listOf(ReviewChoice("Search manually", null)), model.presentation()?.choices)

        model.acceptStillPhotoLabel(emptyList(), ocrFailed = false, context = context)
        assertEquals(IdentificationStatus.UNMATCHED, model.identification?.status)
        assertEquals(IdentificationCopy.NO_LABEL_TEXT, model.confirmation)
        assertNull(model.error)
    }

    @Test
    fun emptyScannerValueShowsNoReview() {
        val model = model()
        assertNull(model.acceptScannedBarcode("   ", "ean13", context))
        assertFalse(model.isShowing)
        assertNotNull(model.error)
    }

    @Test
    fun reviewNeverChangesStock() {
        val product = InventoryProduct(id = soda, name = "Test Soda", sku = "SODA-1", barcode = "111", location = "A", onHand = 4)
        val before = InventoryState(products = listOf(product))
        val model = model()

        model.acceptScannedBarcode("111", "ean13", context)
        model.acceptStillPhotoLabel(listOf(line("Test Soda")), ocrFailed = false, context = context)
        model.pick(soda)
        model.reject()
        model.dismiss()

        val after = ProductIdentification.stateAfterIdentification(before)
        assertEquals(before, after)
        assertEquals(4, after.products.single().onHand)
        assertTrue(after.movements.isEmpty())
        assertFalse(model.identification?.retainsImageBytes ?: false)
    }
}
