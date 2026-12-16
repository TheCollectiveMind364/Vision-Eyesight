package com.collective.vision.camera

/**
 * Frame sources considered for this gate, and whether this build actually
 * runs pixels from that source through [FramePrivacyGate].
 */
internal enum class FramePathStatus {
    /** Pixels exist in the app and pass through the gate before use. */
    GATED,
    /** This build has no such pixel source. */
    NOT_IN_APP,
    /** A camera UI exists, but this app never receives its pixels. */
    NO_PIXELS_IN_APP,
}

internal data class FramePathCoverage(
    val id: String,
    val status: FramePathStatus,
    val note: String,
)

internal fun androidFramePaths(): List<FramePathCoverage> = listOf(
    FramePathCoverage(
        id = "glasses-decoded-preview",
        status = FramePathStatus.GATED,
        note = "MainActivity converts a glasses video frame, then FramePrivacyGate, then the preview bitmap.",
    ),
    FramePathCoverage(
        id = "label-photo",
        status = FramePathStatus.GATED,
        note = "InventoryActivity decodes a chosen still photo, then FramePrivacyGate, then on-device text recognition.",
    ),
    FramePathCoverage(
        id = "phone-camera",
        status = FramePathStatus.NOT_IN_APP,
        note = "No phone-camera preview, capture, or CameraX/Camera2 session exists in this app.",
    ),
    FramePathCoverage(
        id = "play-services-barcode-scanner",
        status = FramePathStatus.NO_PIXELS_IN_APP,
        note = "Google Code Scanner returns a barcode value. The app does not receive a frame to blur.",
    ),
    FramePathCoverage(
        id = "object-detector",
        status = FramePathStatus.NOT_IN_APP,
        note = "No object detector consumes frames. PhysicalInstanceTracker is not fed camera pixels.",
    ),
    FramePathCoverage(
        id = "feature-print",
        status = FramePathStatus.NOT_IN_APP,
        note = "No feature-print path exists.",
    ),
)
