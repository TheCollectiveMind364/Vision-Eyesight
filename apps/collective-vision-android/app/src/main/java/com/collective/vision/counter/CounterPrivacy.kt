package com.collective.vision.counter

import com.collective.vision.camera.*

/** A separate gate instance keeps held face state isolated from glasses and still photos.
 * The synthetic canary must detect its face. Every real face withholds the entire view.
 */
internal fun counterGate(finder: FaceBoxFinder, canary: CanaryFrame, now: () -> Long): FramePrivacyGate {
    // The gate serializes finder calls. Retain the baseline's five-frame hold
    // without storing face coordinates or returning a pixelated face.
    var held = 0
    val strict = FaceBoxFinder { pixels, width, height, rotation, budget ->
        val boxes = finder.findFaces(pixels, width, height, rotation, budget)
        if (pixels !== canary.pixels) {
            if (boxes.isNotEmpty()) {
                held = HELD_FACE_EMPTY_FRAMES
                throw FaceGateDetectException()
            }
            if (held > 0) {
                held--
                throw FaceGateDetectException()
            }
        }
        boxes
    }
    return FramePrivacyGate(finder = strict, canary = canary, clock = now)
}

/** Current inventory of pixel paths including live Counter. The older list
 * is the baseline for the glasses and still-photo app, before this activity.
 */
internal fun counterFramePaths(): List<FramePathCoverage> = androidFramePaths().map {
    if (it.id != "phone-camera") it else FramePathCoverage(
        it.id, FramePathStatus.GATED,
        "Counter withholds faces. Only a released frame can reach preview, label, barcode and image classification."
    )
}
