package com.collective.vision.camera

/**
 * User-visible sentences for the paths this build actually gates.
 * They do not mention a phone camera, a recall percentage, or a device
 * performance result, because those are not established here.
 */
internal object FaceBlurCopy {
    const val GLASSES_PREVIEW_CAPTION =
        "Glasses preview only: each frame is blurred on this phone before it is shown. " +
            "If face protection cannot check a frame, that frame is not shown. Frames are not saved. " +
            "On-device face detection may send usage metrics, not images, to Google."

    const val GLASSES_FLOWING =
        "Glasses video is on. Faces in this preview were blurred on this phone before display. " +
            "This frame is not saved."

    const val GLASSES_WITHHELD_LABEL = "Frame withheld — raw image not shown"

    const val GLASSES_DROPPED_LABEL = "Frame dropped — last checked image kept"

    const val LABEL_PHOTO_CAPTION =
        "A chosen label photo is blurred on this phone before text recognition. " +
            "If the check fails, the photo is discarded and not read. It is not saved."

    const val LABEL_PHOTO_WITHHELD =
        "This photo was not read. Face protection did not accept it, so it was discarded and not saved."

    const val LABEL_PHOTO_UNREADABLE =
        "That photo could not be opened. It was not read."

    const val BARCODE_SCANNER_CAPTION =
        "The barcode scanner runs in Google Play services. This app receives the barcode text, " +
            "not a camera frame, so it cannot blur that scanner preview."

    fun withheldStatus(reason: WithholdReason): String = when (reason) {
        WithholdReason.INVALID_FRAME ->
            "A glasses frame was not shown because it was not a valid image."
        WithholdReason.DETECTOR_NOT_READY ->
            "A glasses frame was not shown because face protection is not ready."
        WithholdReason.CANARY_FAILED ->
            "Glasses frames are withheld because the face-protection self-check has not passed. " +
                "The raw frame was not shown."
        WithholdReason.DETECTION_FAILED ->
            "A glasses frame was not shown because face protection failed. The raw frame was not shown."
        WithholdReason.TIMED_OUT ->
            "A glasses frame was dropped because face protection did not finish in time. " +
                "The raw frame was not shown."
        WithholdReason.CANCELLED ->
            "A glasses frame was dropped because face protection was cancelled. The raw frame was not shown."
    }
}
