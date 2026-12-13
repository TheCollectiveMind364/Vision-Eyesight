package com.collective.vision.camera

/** Pixel rectangle in top-left image coordinates. [right] and [bottom] are exclusive. */
internal data class PixelRect(
    val left: Int,
    val top: Int,
    val right: Int,
    val bottom: Int,
)
