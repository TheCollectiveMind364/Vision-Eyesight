package com.collective.vision.camera

import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/**
 * Pixel box in image coordinates. This is not [android.graphics.Rect]: unit tests
 * run against the Android SDK stubs, whose Rect methods throw or return defaults.
 * On device, ML Kit boxes are copied into this type from the rect fields.
 */
internal data class PixelBox(val left: Int, val top: Int, val right: Int, val bottom: Int) {
    val width: Int get() = right - left
    val height: Int get() = bottom - top
}

/** Smallest pixelation block. Finer blocks can leave a face recognisable. */
internal const val MIN_BLUR_BLOCK_PX = 16

/**
 * Fraction added on each side of a detector box. 0.30 is above the 0.25 minimum
 * so hair and ears are more likely to fall inside the blurred area. This value
 * was not tuned on photographs or on a moto g 2025.
 */
internal const val FACE_BOX_PAD_FRACTION = 0.30f

internal const val MIN_FACE_PAD_FRACTION = 0.25f

/**
 * ML Kit fast-mode minimum face size, as a fraction of image width.
 * The bundled detector's default is 0.1. 0.05 asks it to look for smaller faces.
 * It was not measured on device.
 */
internal const val MIN_FACE_SIZE_RATIO = 0.05f

/**
 * Per-frame detection budget. Approved by James Berry, 2026-12-14.
 * A result that arrives after this budget is discarded and the frame is withheld.
 * Not measured on a moto g 2025.
 */
internal const val FRAME_TIMEOUT_MS = 100L

/** Empty detections that still reuse the last face boxes. The next empty frame does not. */
internal const val HELD_FACE_EMPTY_FRAMES = 5

/** First-load and self-test budget. Longer than a preview frame so model load can finish. */
internal const val CANARY_TIMEOUT_MS = 5_000L

internal const val CANARY_INTERVAL_MS = 5L * 60L * 1000L

internal const val OPAQUE_BLACK = 0xFF000000.toInt()

internal data class BlurRegion(val bounds: PixelBox, val faceWidthPx: Int)

/**
 * Block size for one face. At least 16 pixels, otherwise about one eighth of the
 * face width. Faces narrower than 128 pixels therefore use the 16 pixel minimum,
 * which is coarser than width/8.
 */
internal fun faceBlurBlockSize(faceWidthPx: Int): Int {
    if (faceWidthPx <= 0) throw IllegalArgumentException("face width must be positive")
    return max(MIN_BLUR_BLOCK_PX, faceWidthPx / 8)
}

internal fun padFaceBox(box: PixelBox, fraction: Float = FACE_BOX_PAD_FRACTION): PixelBox {
    require(fraction + 0.0001f >= MIN_FACE_PAD_FRACTION) { "face padding is below 25%" }
    val padX = ceil(box.width * fraction.toDouble()).toInt()
    val padY = ceil(box.height * fraction.toDouble()).toInt()
    return PixelBox(box.left - padX, box.top - padY, box.right + padX, box.bottom + padY)
}

/**
 * Intersection of [rect] with the image. A box that misses the image returns null
 * so the caller does not paint a one-pixel strip along the edge.
 */
internal fun clipToImage(rect: PixelBox, width: Int, height: Int): PixelBox? {
    val left = max(rect.left, 0)
    val top = max(rect.top, 0)
    val right = min(rect.right, width)
    val bottom = min(rect.bottom, height)
    if (left >= right || top >= bottom) return null
    return PixelBox(left, top, right, bottom)
}

/**
 * ML Kit rotation is clockwise degrees that make the bitmap upright.
 * For [InputImage.fromBitmap], boxes come back in that upright space.
 * Blur and display use the source bitmap, so boxes are mapped back onto it.
 * 0, 90, 180, and 270 are the only values ML Kit accepts.
 */
internal fun normalizeRotation(degrees: Int): Int {
    val wrapped = ((degrees % 360) + 360) % 360
    if (wrapped != 0 && wrapped != 90 && wrapped != 180 && wrapped != 270) {
        throw IllegalArgumentException("rotation must be a multiple of 90")
    }
    return wrapped
}

/**
 * Maps a detector box from upright space back onto the source bitmap.
 * [rotationDegrees] is the clockwise rotation that was passed to ML Kit.
 */
internal fun mapUprightBoxToSource(
    box: PixelBox,
    sourceWidth: Int,
    sourceHeight: Int,
    rotationDegrees: Int,
): PixelBox {
    val rotation = normalizeRotation(rotationDegrees)
    if (rotation == 0) return box
    if (box.width <= 0 || box.height <= 0) return box
    val corners = listOf(
        box.left to box.top,
        box.right - 1 to box.top,
        box.left to box.bottom - 1,
        box.right - 1 to box.bottom - 1,
    )
    val mapped = corners.map { (x, y) -> uprightToSource(x, y, sourceWidth, sourceHeight, rotation) }
    val left = mapped.minOf { it.first }
    val top = mapped.minOf { it.second }
    val right = mapped.maxOf { it.first } + 1
    val bottom = mapped.maxOf { it.second } + 1
    return PixelBox(left, top, right, bottom)
}

private fun uprightToSource(x: Int, y: Int, sourceWidth: Int, sourceHeight: Int, rotation: Int): Pair<Int, Int> {
    return when (rotation) {
        90 -> y to (sourceHeight - 1 - x)
        180 -> (sourceWidth - 1 - x) to (sourceHeight - 1 - y)
        270 -> (sourceWidth - 1 - y) to x
        else -> x to y
    }
}

internal fun intersectionOverUnion(a: PixelBox, b: PixelBox): Double {
    val left = max(a.left, b.left)
    val top = max(a.top, b.top)
    val right = min(a.right, b.right)
    val bottom = min(a.bottom, b.bottom)
    val intersectionWidth = (right - left).coerceAtLeast(0)
    val intersectionHeight = (bottom - top).coerceAtLeast(0)
    val intersection = intersectionWidth.toLong() * intersectionHeight.toLong()
    val areaA = a.width.toLong() * a.height.toLong()
    val areaB = b.width.toLong() * b.height.toLong()
    val union = areaA + areaB - intersection
    if (union <= 0L) return 0.0
    return intersection.toDouble() / union.toDouble()
}
