package com.collective.vision.inventory

import kotlin.math.max
import kotlin.math.min
import java.util.UUID

/** Normalized image-space rectangle; coordinates are expected in 0..1. */
data class NormalizedObjectBounds(
    val x: Float,
    val y: Float,
    val width: Float,
    val height: Float,
) {
    val isValid: Boolean
        get() = x.isFinite() && y.isFinite() && width.isFinite() && height.isFinite() &&
            x >= 0f && y >= 0f && width > 0f && height > 0f &&
            x + width <= 1f && y + height <= 1f

    fun intersectionOverUnion(other: NormalizedObjectBounds): Float {
        val left = max(x, other.x)
        val top = max(y, other.y)
        val right = min(x + width, other.x + other.width)
        val bottom = min(y + height, other.y + other.height)
        val intersection = max(0f, right - left) * max(0f, bottom - top)
        val union = width * height + other.width * other.height - intersection
        return if (union > 0f) intersection / union else 0f
    }
}

/** One object-detector result. productKey is SKU identity, not instance identity. */
data class ProductObjectObservation(
    val productKey: String,
    val bounds: NormalizedObjectBounds,
    val confidence: Float,
) {
    val isValid: Boolean
        get() = productKey.isNotBlank() && bounds.isValid &&
            confidence.isFinite() && confidence in 0f..1f
}

data class PhysicalInstanceEvent(
    val instanceId: String,
    val productKey: String,
    val kind: Kind,
) {
    enum class Kind { COUNTED, MANUAL_REVIEW }
}

/**
 * Session-local tracker for object-level camera detections.
 *
 * Feed it once per real camera frame with bounding boxes from an object detector.
 * Barcode/OCR label rectangles are not valid substitutes for physical-object boxes.
 * This class does not persist inventory or perform product recognition.
 *
 * It still does not receive camera pixels. No object detector in this app feeds it.
 * Any future detector has to run on a frame [com.collective.vision.camera.FramePrivacyGate]
 * has already released.
 */
class PhysicalInstanceTracker(
    private val minimumConsecutiveHits: Int = 2,
    private val maximumMissedFrames: Int = 3,
    private val minimumIou: Float = 0.25f,
    private val reacquisitionReviewFrames: Int = 30,
) {
    private data class Track(
        val id: String,
        val productKey: String,
        var bounds: NormalizedObjectBounds,
        var consecutiveHits: Int,
        var missedFrames: Int = 0,
        var emitted: Boolean = false,
    )
    private data class RecentlyLost(
        val id: String,
        val productKey: String,
        val bounds: NormalizedObjectBounds,
        var framesSinceLost: Int = 0,
    )

    private val tracks = mutableListOf<Track>()
    private val recentlyLost = mutableListOf<RecentlyLost>()
    var frameNumber: Int = 0
        private set

    fun reset() {
        frameNumber = 0
        tracks.clear()
        recentlyLost.clear()
    }

    /** Emits a single COUNTED event for each confirmed new instance. */
    fun observe(observations: List<ProductObjectObservation>): List<PhysicalInstanceEvent> {
        val validObservations = observations.filter { it.isValid }
        frameNumber += 1
        recentlyLost.forEach { it.framesSinceLost += 1 }
        recentlyLost.removeAll { it.framesSinceLost > reacquisitionReviewFrames }

        val events = mutableListOf<PhysicalInstanceEvent>()
        val matchedTracks = mutableSetOf<Int>()
        val matchedObservations = mutableSetOf<Int>()
        val candidates = tracks.indices.flatMap { trackIndex ->
            validObservations.indices.mapNotNull { observationIndex ->
                val track = tracks[trackIndex]
                val observation = validObservations[observationIndex]
                if (track.productKey != observation.productKey) null
                else {
                    val overlap = track.bounds.intersectionOverUnion(observation.bounds)
                    if (overlap >= minimumIou) Triple(trackIndex, observationIndex, overlap) else null
                }
            }
        }.sortedByDescending { it.third }

        for ((trackIndex, observationIndex, _) in candidates) {
            if (!matchedTracks.add(trackIndex)) continue
            if (!matchedObservations.add(observationIndex)) {
                matchedTracks.remove(trackIndex)
                continue
            }
            val track = tracks[trackIndex]
            val observation = validObservations[observationIndex]
            track.bounds = observation.bounds
            track.missedFrames = 0
            track.consecutiveHits += 1
            if (!track.emitted && track.consecutiveHits >= minimumConsecutiveHits && observation.confidence >= 0.5f) {
                track.emitted = true
                events += PhysicalInstanceEvent(track.id, track.productKey, PhysicalInstanceEvent.Kind.COUNTED)
            }
        }

        tracks.indices.filterNot { it in matchedTracks }.forEach {
            tracks[it].missedFrames += 1
            tracks[it].consecutiveHits = 0
        }

        validObservations.indices.filterNot { it in matchedObservations }.forEach { index ->
            val observation = validObservations[index]
            val lost = recentlyLost.firstOrNull {
                it.productKey == observation.productKey &&
                    it.bounds.intersectionOverUnion(observation.bounds) >= minimumIou
            }
            if (lost != null) {
                events += PhysicalInstanceEvent(lost.id, observation.productKey, PhysicalInstanceEvent.Kind.MANUAL_REVIEW)
                recentlyLost.removeAll { it.id == lost.id }
            } else {
                tracks += Track(
                    id = UUID.randomUUID().toString(),
                    productKey = observation.productKey,
                    bounds = observation.bounds,
                    consecutiveHits = 1,
                )
            }
        }

        val expired = tracks.filter { it.missedFrames > maximumMissedFrames }
        expired.filter { it.emitted }.forEach {
            recentlyLost += RecentlyLost(it.id, it.productKey, it.bounds)
        }
        tracks.removeAll { it.missedFrames > maximumMissedFrames }
        return events
    }
}
