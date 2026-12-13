package com.collective.vision.inventory

import java.util.UUID

/**
 * IoU association from on-device detector boxes to stable instance ids.
 *
 * Pixels stay in FramePrivacyGate. This type sees categories and boxes only.
 * Thresholds match [PhysicalInstanceTracker] defaults and are not retuned here.
 * The float16 EfficientDet-Lite0 model and the COCO allow-list are unchanged.
 * A person box is a review row and is never a count.
 */
class DetectionTrackAssociator(
    private val minimumConsecutiveHits: Int = 2,
    private val maximumMissedFrames: Int = 3,
    private val minimumIou: Float = 0.25f,
    private val minimumObjectConfidence: Float = 0.5f,
) {
    data class Box(
        val category: String,
        val bounds: NormalizedObjectBounds,
        val confidence: Float,
    )

    data class Evidence(
        val bounds: NormalizedObjectBounds,
        val key: String,
        val name: String,
        val confidence: Float,
    )

    enum class Disposition { TRACKING, STABLE, PERSON_REVIEW, AMBIGUOUS_EVIDENCE }

    data class Track(
        val instanceId: String,
        val category: String,
        val bounds: NormalizedObjectBounds,
        val confidence: Float,
        val consecutiveHits: Int,
        val evidenceKey: String?,
        val evidenceName: String?,
        val disposition: Disposition,
    ) {
        fun reviewText(): String? = when (disposition) {
            Disposition.PERSON_REVIEW -> "Person in frame · not counted"
            Disposition.AMBIGUOUS_EVIDENCE -> "Label overlaps more than one object · not counted"
            Disposition.TRACKING, Disposition.STABLE -> null
        }
    }

    /** COCO categories that may be physical units. Not SKUs. */
    companion object {
        val COUNTABLE_CATEGORIES = setOf("bottle", "cup", "bowl", "wine glass")
        const val PERSON = "person"

        fun admits(category: String): Boolean =
            category in COUNTABLE_CATEGORIES || category == PERSON
    }

    private data class Slot(
        val id: String,
        val category: String,
        var bounds: NormalizedObjectBounds,
        var confidence: Float,
        var consecutiveHits: Int,
        var missedFrames: Int = 0,
        var evidenceKey: String? = null,
        var evidenceName: String? = null,
        var ambiguous: Boolean = false,
    )

    private val slots = mutableListOf<Slot>()
    private var lastFrame = -1

    fun reset() {
        slots.clear()
        lastFrame = -1
    }

    fun observe(frame: Int, boxes: List<Box>, evidence: List<Evidence>): List<Track> {
        if (frame <= lastFrame) return emptyList()
        lastFrame = frame
        val visible = boxes.filter {
            admits(it.category) && it.bounds.isValid && it.confidence.isFinite()
        }

        val matchedSlots = mutableSetOf<Int>()
        val matchedBoxes = mutableSetOf<Int>()
        val pairs = slots.indices.flatMap { slotIndex ->
            visible.indices.mapNotNull { boxIndex ->
                val slot = slots[slotIndex]
                val box = visible[boxIndex]
                if (slot.category != box.category) null
                else {
                    val overlap = slot.bounds.intersectionOverUnion(box.bounds)
                    if (overlap >= minimumIou) Triple(slotIndex, boxIndex, overlap) else null
                }
            }
        }.sortedByDescending { it.third }

        for ((slotIndex, boxIndex, _) in pairs) {
            if (!matchedSlots.add(slotIndex)) continue
            if (!matchedBoxes.add(boxIndex)) {
                matchedSlots.remove(slotIndex)
                continue
            }
            val box = visible[boxIndex]
            val slot = slots[slotIndex]
            slot.bounds = box.bounds
            slot.confidence = box.confidence
            slot.missedFrames = 0
            slot.consecutiveHits += 1
            slot.evidenceKey = null
            slot.evidenceName = null
            slot.ambiguous = false
        }

        slots.indices.filterNot { it in matchedSlots }.forEach {
            slots[it].missedFrames += 1
            slots[it].consecutiveHits = 0
            slots[it].evidenceKey = null
            slots[it].ambiguous = false
        }

        visible.indices.filterNot { it in matchedBoxes }.forEach { boxIndex ->
            val box = visible[boxIndex]
            slots += Slot(
                id = UUID.randomUUID().toString(),
                category = box.category,
                bounds = box.bounds,
                confidence = box.confidence,
                consecutiveHits = 1,
            )
        }

        val hitsByBox = mutableMapOf<Int, MutableList<Evidence>>()
        for (item in evidence) {
            if (!item.bounds.isValid) continue
            val hits = visible.indices.filter {
                visible[it].bounds.intersectionOverUnion(item.bounds) > 0f
            }
            if (hits.size > 1) {
                for (index in hits) {
                    val slotIndex = slotIndex(visible[index]) ?: continue
                    slots[slotIndex].ambiguous = true
                    slots[slotIndex].evidenceKey = null
                    slots[slotIndex].evidenceName = item.name
                }
            } else if (hits.size == 1) {
                hitsByBox.getOrPut(hits.first()) { mutableListOf() }.add(item)
            }
        }

        for ((boxIndex, items) in hitsByBox) {
            val slotIndex = slotIndex(visible[boxIndex]) ?: continue
            if (slots[slotIndex].ambiguous) continue
            if (items.size != 1) {
                slots[slotIndex].ambiguous = true
                slots[slotIndex].evidenceKey = null
                continue
            }
            val item = items.first()
            val box = visible[boxIndex]
            val region = item.bounds
            val contained = region.x >= box.bounds.x && region.y >= box.bounds.y &&
                region.x + region.width <= box.bounds.x + box.bounds.width &&
                region.y + region.height <= box.bounds.y + box.bounds.height
            val sole = visible.indices.none { other ->
                other != boxIndex && visible[other].bounds.intersectionOverUnion(region) > 0f
            }
            if (!contained || !sole || !item.key.startsWith("sku:") || item.key.length <= 4 ||
                item.confidence !in 0.9f..1f || box.confidence !in minimumObjectConfidence..1f ||
                box.category == PERSON
            ) {
                continue
            }
            slots[slotIndex].evidenceKey = item.key
            slots[slotIndex].evidenceName = item.name
        }

        val published = slots.filter { it.missedFrames == 0 }.map { slot ->
            val disposition = when {
                slot.category == PERSON -> Disposition.PERSON_REVIEW
                slot.ambiguous -> Disposition.AMBIGUOUS_EVIDENCE
                slot.category in COUNTABLE_CATEGORIES &&
                    slot.consecutiveHits >= minimumConsecutiveHits &&
                    slot.confidence in minimumObjectConfidence..1f -> Disposition.STABLE
                else -> Disposition.TRACKING
            }
            val hideEvidence = disposition == Disposition.PERSON_REVIEW ||
                disposition == Disposition.AMBIGUOUS_EVIDENCE
            Track(
                instanceId = slot.id,
                category = slot.category,
                bounds = slot.bounds,
                confidence = slot.confidence,
                consecutiveHits = slot.consecutiveHits,
                evidenceKey = if (hideEvidence) null else slot.evidenceKey,
                evidenceName = slot.evidenceName,
                disposition = disposition,
            )
        }
        slots.removeAll { it.missedFrames > maximumMissedFrames }
        return published
    }

    private fun slotIndex(box: Box): Int? =
        slots.indexOfFirst { it.missedFrames == 0 && it.category == box.category && it.bounds == box.bounds }
            .takeIf { it >= 0 }
}
