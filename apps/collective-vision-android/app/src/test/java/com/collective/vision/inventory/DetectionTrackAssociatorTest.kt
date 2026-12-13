package com.collective.vision.inventory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class DetectionTrackAssociatorTest {
    private fun box(x: Float, category: String = "bottle", confidence: Float = 0.9f) =
        DetectionTrackAssociator.Box(category, NormalizedObjectBounds(x, 0.1f, 0.3f, 0.6f), confidence)

    private fun evidence(x: Float, key: String = "sku:milk") =
        DetectionTrackAssociator.Evidence(NormalizedObjectBounds(x, 0.3f, 0.08f, 0.1f), key, key, 0.99f)

    @Test fun allowListAndPersonPolicyStayAsRecorded() {
        assertEquals(setOf("bottle", "cup", "bowl", "wine glass"), DetectionTrackAssociator.COUNTABLE_CATEGORIES)
        assertTrue("person" !in DetectionTrackAssociator.COUNTABLE_CATEGORIES)
        assertTrue(DetectionTrackAssociator.admits("person"))
        assertTrue(!DetectionTrackAssociator.admits("car"))
    }

    @Test fun twoBoxesKeepSeparateIdsAfterTheyStabilize() {
        val associator = DetectionTrackAssociator()
        val first = associator.observe(1, listOf(box(0.05f), box(0.6f)), emptyList())
        assertEquals(2, first.size)
        assertTrue(first.all { it.disposition == DetectionTrackAssociator.Disposition.TRACKING })
        val second = associator.observe(2, listOf(box(0.05f), box(0.6f)), emptyList())
        assertEquals(first.map { it.instanceId }.toSet(), second.map { it.instanceId }.toSet())
        assertTrue(second.all { it.disposition == DetectionTrackAssociator.Disposition.STABLE && it.consecutiveHits == 2 })
    }

    @Test fun repeatedFrameDoesNotAdvanceTracks() {
        val associator = DetectionTrackAssociator()
        associator.observe(3, listOf(box(0.05f)), emptyList())
        assertTrue(associator.observe(3, listOf(box(0.05f)), emptyList()).isEmpty())
    }

    @Test fun personIsReviewAndNeverStable() {
        val associator = DetectionTrackAssociator()
        val rows = associator.observe(1, listOf(box(0.2f, "person", 0.99f)), listOf(evidence(0.25f)))
        assertEquals(DetectionTrackAssociator.Disposition.PERSON_REVIEW, rows.single().disposition)
        assertNull(rows.single().evidenceKey)
        assertEquals("Person in frame · not counted", rows.single().reviewText())
        val later = associator.observe(2, listOf(box(0.2f, "person")), emptyList())
        assertEquals(DetectionTrackAssociator.Disposition.PERSON_REVIEW, later.single().disposition)
        assertEquals(rows.single().instanceId, later.single().instanceId)
    }

    @Test fun oneLabelInsideOneBoxAttachesThatSku() {
        val associator = DetectionTrackAssociator()
        val rows = associator.observe(1, listOf(box(0.1f)), listOf(evidence(0.2f)))
        assertEquals("sku:milk", rows.single().evidenceKey)
        assertNull(rows.single().reviewText())
    }

    @Test fun oneLabelAcrossTwoBoxesAssignsNoSku() {
        val associator = DetectionTrackAssociator()
        val rows = associator.observe(1, listOf(box(0.1f), box(0.2f)), listOf(evidence(0.22f)))
        assertEquals(2, rows.size)
        assertTrue(rows.all {
            it.evidenceKey == null && it.disposition == DetectionTrackAssociator.Disposition.AMBIGUOUS_EVIDENCE
        })
        assertTrue(rows.all { it.reviewText() != null })
    }

    @Test fun labelWithoutABoxDoesNotInventAnInstance() {
        val associator = DetectionTrackAssociator()
        assertTrue(associator.observe(1, emptyList(), listOf(evidence(0.2f))).isEmpty())
    }

    @Test fun resetDropsInstanceIds() {
        val associator = DetectionTrackAssociator()
        val before = associator.observe(1, listOf(box(0.1f)), emptyList())
        associator.reset()
        val after = associator.observe(1, listOf(box(0.1f)), emptyList())
        assertTrue(before.single().instanceId != after.single().instanceId)
    }
}
