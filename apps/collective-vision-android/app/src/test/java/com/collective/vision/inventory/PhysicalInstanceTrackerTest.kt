package com.collective.vision.inventory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class PhysicalInstanceTrackerTest {
    private fun box(x: Float) = NormalizedObjectBounds(x, 0.2f, 0.2f, 0.2f)
    private fun observation(key: String = "sku-a", x: Float) =
        ProductObjectObservation(key, box(x), 0.95f)

    @Test fun repeatedFramesCountOnePhysicalObjectOnce() {
        val tracker = PhysicalInstanceTracker()
        assertTrue(tracker.observe(listOf(observation(x = 0.1f))).isEmpty())
        val first = tracker.observe(listOf(observation(x = 0.11f)))
        assertEquals(1, first.size)
        assertEquals(PhysicalInstanceEvent.Kind.COUNTED, first.single().kind)
        repeat(10) { assertTrue(tracker.observe(listOf(observation(x = 0.1f))).isEmpty()) }
    }

    @Test fun twoSameSkuObjectsReceiveSeparateCounts() {
        val tracker = PhysicalInstanceTracker()
        val pair = listOf(observation(x = 0.05f), observation(x = 0.65f))
        assertTrue(tracker.observe(pair).isEmpty())
        val events = tracker.observe(pair)
        assertEquals(2, events.size)
        assertTrue(events.all { it.kind == PhysicalInstanceEvent.Kind.COUNTED })
        assertEquals(2, events.map { it.instanceId }.toSet().size)
    }

    @Test fun differentProductsAreTrackedSeparately() {
        val tracker = PhysicalInstanceTracker()
        val frame = listOf(observation("sku-a", 0.05f), observation("sku-b", 0.65f))
        tracker.observe(frame)
        val events = tracker.observe(frame)
        assertEquals(setOf("sku-a", "sku-b"), events.map { it.productKey }.toSet())
    }

    @Test fun reappearanceAfterTrackLossRequiresManualReview() {
        val tracker = PhysicalInstanceTracker(maximumMissedFrames = 1)
        tracker.observe(listOf(observation(x = 0.1f)))
        assertEquals(1, tracker.observe(listOf(observation(x = 0.1f))).size)
        tracker.observe(emptyList())
        tracker.observe(emptyList())
        assertTrue(tracker.observe(listOf(observation(x = 0.1f))).isEmpty())
        val review = tracker.observe(listOf(observation(x = 0.1f)))
        assertEquals(1, review.size)
        assertEquals(PhysicalInstanceEvent.Kind.MANUAL_REVIEW, review.single().kind)
    }

    @Test fun lowConfidenceObjectDoesNotConfirmCount() {
        val tracker = PhysicalInstanceTracker()
        val low = ProductObjectObservation("sku-a", box(0.1f), 0.3f)
        tracker.observe(listOf(low))
        assertTrue(tracker.observe(listOf(low)).isEmpty())
    }
}
