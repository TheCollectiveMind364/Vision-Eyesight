package com.collective.vision.camera

/**
 * Recall of ground-truth heads. A head counts as found when some detection has
 * intersection-over-union of at least [RECALL_IOU] with that head.
 *
 * [RecallReport.meetsReleaseFloorArithmetic] is only the comparison against
 * 99% standard and 95% hard. It is not a claim that those floors were measured
 * with ML Kit, and it is not a claim about real faces or about a moto g 2025.
 */
internal const val RECALL_IOU = 0.5
internal const val RELEASE_STANDARD_RECALL = 0.99
internal const val RELEASE_HARD_RECALL = 0.95

internal data class RecallReport(
    val standardFaces: Int,
    val standardHits: Int,
    val hardFaces: Int,
    val hardHits: Int,
    val detectorErrors: Int,
    val iouThreshold: Double,
    val measuredWithDetector: String,
) {
    val standardRecall: Double
        get() = if (standardFaces == 0) Double.NaN else standardHits.toDouble() / standardFaces.toDouble()
    val hardRecall: Double
        get() = if (hardFaces == 0) Double.NaN else hardHits.toDouble() / hardFaces.toDouble()
    val meetsReleaseFloorArithmetic: Boolean
        get() = standardRecall >= RELEASE_STANDARD_RECALL && hardRecall >= RELEASE_HARD_RECALL
}

internal object FaceRecallHarness {
    fun measure(
        fixtures: List<FaceFixture>,
        finder: FaceBoxFinder,
        measuredWithDetector: String,
        iouThreshold: Double = RECALL_IOU,
        timeoutMs: Long = CANARY_TIMEOUT_MS,
    ): RecallReport {
        var standardFaces = 0
        var standardHits = 0
        var hardFaces = 0
        var hardHits = 0
        var detectorErrors = 0
        for (fixture in fixtures) {
            val detections = try {
                finder.findFaces(fixture.pixels, fixture.width, fixture.height, 0, timeoutMs)
            } catch (error: Exception) {
                detectorErrors++
                emptyList()
            }
            val hits = fixture.faces.count { truth ->
                detections.any { detection -> intersectionOverUnion(detection, truth) >= iouThreshold }
            }
            when (fixture.difficulty) {
                FaceFixtureDifficulty.STANDARD -> {
                    standardFaces += fixture.faces.size
                    standardHits += hits
                }
                FaceFixtureDifficulty.HARD -> {
                    hardFaces += fixture.faces.size
                    hardHits += hits
                }
            }
        }
        return RecallReport(
            standardFaces = standardFaces,
            standardHits = standardHits,
            hardFaces = hardFaces,
            hardHits = hardHits,
            detectorErrors = detectorErrors,
            iouThreshold = iouThreshold,
            measuredWithDetector = measuredWithDetector,
        )
    }
}
