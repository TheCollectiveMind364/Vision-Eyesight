package com.collective.vision.camera

/**
 * Rotation passed to ML Kit, checked against the pixels this app actually displays.
 *
 * Phone camera: CameraX YUV frames are decoded to a bitmap without an additional rotation;
 * face boxes and the displayed preview therefore share that same pixel space.
 *
 * Glasses: Meta DAT `VideoFrame` in mwdat-camera 1.1.1 is
 * (buffer, width, height, presentationTimeUs, isCompressed, isCodecConfig).
 * It has no rotation field. The preview bitmap is those pixels with no extra
 * rotation, so ML Kit is given 0 degrees and boxes stay in that pixel space.
 *
 * Label photos: `ImageDecoder` applies EXIF orientation before `getPixels`.
 * The bitmap the gate blurs is already upright, so ML Kit is given 0 degrees.
 * A non-zero rotation is still mapped back onto the source bitmap by
 * [mapUprightBoxToSource] if a future frame reports one.
 */
internal object FrameOrientation {
    fun glassesStreamDegrees(): Int = 0

    fun phoneCameraDegrees(): Int = 0

    fun labelPhotoDegrees(): Int = 0
}

internal enum class FrameSource {
    GLASSES_PREVIEW,
    PHONE_PREVIEW,
    LABEL_PHOTO,
}

/** The preview bitmap is built only from a frame the gate released. */
internal object PreviewFrame {
    fun argb(frame: ReleasedFrame): IntArray = frame.pixels
}
