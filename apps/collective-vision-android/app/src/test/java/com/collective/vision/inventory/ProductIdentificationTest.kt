package com.collective.vision.inventory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ProductIdentificationTest {
    private val tenant = "11111111-1111-4111-8111-111111111111"
    private val user = "33333333-3333-4333-8333-333333333333"
    private val soda = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1"
    private val water = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa3"
    private val context = TenantContext(user, tenant, TenantRole.STAFF)

    @Test
    fun refusedContextIsUnavailableWithNoCandidates() {
        val spy = SpyCatalog()
        val result = ProductIdentification.identify(spy, null, DecodedBarcode("111", "EAN-13"), null, false)

        assertEquals(IdentificationStatus.UNAVAILABLE, result.status)
        assertEquals("unavailable", result.statusName)
        assertTrue(result.candidateProductIds.isEmpty())
        assertTrue(result.requiresHumanSelection)
        assertEquals(1, spy.barcodeCalls)
        assertEquals(0, spy.labelCalls)
        assertFalse(result.retainsImageBytes)
        assertEquals(IdentificationCopy.REFUSED, result.note)
    }

    @Test
    fun uniqueBarcodeIsTheOnlyAutomaticMatch() {
        val spy = SpyCatalog()
        spy.barcodeProductId = soda
        val result = ProductIdentification.identify(
            spy, context, DecodedBarcode("111", "VNBarcodeSymbologyEAN13"), null, false,
        )

        assertEquals(IdentificationMethod.BARCODE, result.method)
        assertEquals("barcode", result.methodName)
        assertEquals(IdentificationStatus.MATCHED, result.status)
        assertFalse(result.requiresHumanSelection)
        assertEquals(listOf(soda), result.candidateProductIds)
        assertEquals(1.0, result.rankedCandidates.single().score, 0.0)
        assertEquals("ean13", result.barcodeSymbology)
        assertEquals("111", result.rawBarcodeValue)
        assertEquals(0, spy.labelCalls)
        assertFalse(ProductIdentification.shouldContinueToOcr(result))
    }

    @Test
    fun ocrCandidatesAreRankedAndNeverMatched() {
        val spy = SpyCatalog()
        val lines = listOf(IdentificationTextLine("Sparkling Water", 0.1, 0.2, 0.3, 0.05))
        spy.labelCandidates = listOf(
            LabelCatalogCandidate(water, 0.92),
            LabelCatalogCandidate(soda, 0.53),
        )
        val result = ProductIdentification.identify(
            spy, context, DecodedBarcode("missing", "qr"), lines, false,
        )

        assertEquals(IdentificationMethod.OCR, result.method)
        assertEquals("ocr", result.methodName)
        assertEquals(IdentificationStatus.AMBIGUOUS, result.status)
        assertTrue(result.requiresHumanSelection)
        assertEquals(listOf(water, soda), result.candidateProductIds)
        assertTrue(result.rankedCandidates.all { it.score < 1.0 })
        assertEquals(IdentificationStatus.AMBIGUOUS, result.status)
        val review = reviewPresentation(result, mapOf(water to "Sparkling Water", soda to "Test Soda"))
        assertEquals("Choose a product", review.title)
        assertTrue(review.message.contains("box 0.10, 0.20, 0.30, 0.05"))
        assertEquals(water, review.choices[0].productId)
        assertNull(review.choices.last().productId)
        val picked = IdentificationReview(result).pick(water)
        assertTrue(picked.choice is IdentificationPick.Picked)
        assertEquals(IdentificationStatus.AMBIGUOUS, picked.result.status)
        assertEquals(result, IdentificationReview(result).pick("not-a-candidate").result)
    }

    @Test
    fun singleOcrCandidateStillNeedsAPerson() {
        val spy = SpyCatalog()
        spy.labelCandidates = listOf(LabelCatalogCandidate(water, 0.92))
        val result = ProductIdentification.identify(
            spy, context, null, listOf(IdentificationTextLine("Sparkling Water", 0.0, 0.0, 1.0, 0.1)), false,
        )

        assertEquals(IdentificationMethod.OCR, result.method)
        assertEquals(IdentificationStatus.AMBIGUOUS, result.status)
        assertTrue(result.requiresHumanSelection)
        assertEquals(listOf(water), result.candidateProductIds)
    }

    @Test
    fun failureFallbacksLeaveManualSearchAndDoNotMatch() {
        val spy = SpyCatalog()
        val unknown = ProductIdentification.identify(spy, context, DecodedBarcode("404", "code128"), null, false)
        assertEquals(IdentificationStatus.UNMATCHED, unknown.status)
        assertTrue(unknown.candidateProductIds.isEmpty())
        assertEquals(0, spy.labelCalls)
        assertEquals("No catalog match", reviewPresentation(unknown, emptyMap()).title)
        assertTrue(ProductIdentification.shouldContinueToOcr(unknown))

        val failed = ProductIdentification.identify(spy, context, DecodedBarcode("404", "code128"), null, true)
        assertEquals(IdentificationStatus.UNAVAILABLE, failed.status)
        assertEquals(IdentificationCopy.OCR_FAILED, failed.note)
        assertEquals(0, spy.labelCalls)
        assertFalse(ProductIdentification.shouldContinueToOcr(failed))

        val emptyOcr = ProductIdentification.identify(spy, context, null, emptyList(), false)
        assertEquals(IdentificationStatus.UNMATCHED, emptyOcr.status)
        assertEquals(IdentificationCopy.NO_LABEL_TEXT, emptyOcr.note)
        assertEquals(1, spy.labelCalls)

        assertFalse(ProductIdentification.shouldReadLabels(BarcodeCatalogMatch(soda, false), liveFrame = false))
        assertFalse(ProductIdentification.shouldReadLabels(BarcodeCatalogMatch(null, true), liveFrame = false))
        assertFalse(ProductIdentification.shouldReadLabels(BarcodeCatalogMatch(null, false), liveFrame = true))
        assertTrue(ProductIdentification.shouldReadLabels(BarcodeCatalogMatch(null, false), liveFrame = false))
        assertFalse(ProductIdentification.liveFrameOcrAfterUnknownBarcode)
    }

    @Test
    fun liveHookIsDisabledAndIdentificationDoesNotChangeStock() {
        val live = DisabledLiveFrameIdentification.identify()
        assertFalse(DisabledLiveFrameIdentification.ENABLED)
        assertEquals(IdentificationStatus.UNAVAILABLE, live.status)
        assertTrue(live.candidateProductIds.isEmpty())
        assertEquals(IdentificationCopy.LIVE_DISABLED, live.note)

        val state = InventoryState(
            products = listOf(InventoryProduct(id = "p", name = "Test Soda", sku = "SODA-1", location = "A", onHand = 4)),
        )
        assertEquals(state, ProductIdentification.stateAfterIdentification(state))
        assertEquals(4, state.products.single().onHand)
    }

    @Test
    fun symbologyNamesAreNormalized() {
        assertEquals("ean13", BarcodeSymbologyNormalizer.normalize("VNBarcodeSymbologyEAN13"))
        assertEquals("ean13", BarcodeSymbologyNormalizer.normalize("EAN-13"))
        assertEquals("upca", BarcodeSymbologyNormalizer.normalize("UPC-A"))
        assertEquals("qr", BarcodeSymbologyNormalizer.normalize("org.iso.QRCode"))
        assertEquals("code128", BarcodeSymbologyNormalizer.normalize("Code128"))
        assertEquals("unknown", BarcodeSymbologyNormalizer.normalize(" "))
    }

    @Test
    fun rejectDoesNotAcceptAnOcrCandidateAsMatched() {
        val result = ProductIdentificationResult(
            method = IdentificationMethod.OCR,
            rawBarcodeValue = null,
            barcodeSymbology = null,
            recognizedLines = emptyList(),
            rankedCandidates = listOf(RankedCatalogCandidate(water, 0.9, "suggestion")),
            requiresHumanSelection = true,
            status = IdentificationStatus.AMBIGUOUS,
            note = IdentificationCopy.OCR_REVIEW,
        )
        val rejected = IdentificationReview(result).reject()
        assertTrue(rejected.choice is IdentificationPick.Rejected)
        assertEquals(IdentificationStatus.AMBIGUOUS, rejected.result.status)
        assertFalse(IdentificationReview(result.copy(method = IdentificationMethod.BARCODE, status = IdentificationStatus.MATCHED)).pick(water).choice is IdentificationPick.Picked)
    }

    private class SpyCatalog : TenantBoundCatalog {
        var barcodeCalls = 0
        var labelCalls = 0
        var barcodeProductId: String? = null
        var labelCandidates: List<LabelCatalogCandidate> = emptyList()

        override fun matchBarcode(rawValue: String, tenantId: String, context: TenantContext?): BarcodeCatalogMatch {
            barcodeCalls += 1
            return BarcodeCatalogMatch(barcodeProductId, false)
        }

        override fun matchLabelLines(lines: List<String>, tenantId: String, context: TenantContext?): LabelCatalogMatch {
            labelCalls += 1
            return LabelCatalogMatch(labelCandidates, false)
        }
    }
}