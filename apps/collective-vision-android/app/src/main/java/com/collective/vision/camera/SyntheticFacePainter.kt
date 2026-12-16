package com.collective.vision.camera

import kotlin.math.sqrt

internal enum class FaceOcclusion { NONE, MOUTH, EYES }

internal data class DrawnFace(
    val head: PixelBox,
    val skin: Int = 0xFFD7A37A.toInt(),
    val contrastTowardBackground: Float = 0f,
    val occlusion: FaceOcclusion = FaceOcclusion.NONE,
    val profile: Float = 0f,
)

/**
 * Deterministic drawings of faces. These are not photographs, not scans, and not
 * samples from a face dataset. Nothing here is a real person's likeness.
 */
internal object SyntheticFacePainter {
    const val SOURCE =
        "Drawn in this repository by SyntheticFacePainter " +
            "(apps/collective-vision-android). Not a photograph and not taken from a dataset."
    const val LICENCE =
        "Project-owned synthetic drawing. No third-party image licence. " +
            "No real person's likeness was copied."

    fun paint(
        width: Int,
        height: Int,
        background: Int,
        faces: List<DrawnFace>,
        noiseAmplitude: Int = 0,
        seed: Int = 1,
        darken: Float = 1f,
    ): IntArray {
        require(width > 0 && height > 0)
        val pixels = IntArray(width * height) { background }
        if (noiseAmplitude > 0) {
            var state = seed
            for (index in pixels.indices) {
                state = state * 1103515245 + 12345
                val jitter = ((state ushr 16) and 0xff) - 128
                pixels[index] = shiftColor(pixels[index], jitter * noiseAmplitude / 128)
            }
        }
        for (face in faces) {
            drawFace(pixels, width, height, background, face)
        }
        if (darken < 0.999f) {
            for (index in pixels.indices) {
                pixels[index] = scaleColor(pixels[index], darken)
            }
        }
        return pixels
    }

    private fun drawFace(
        pixels: IntArray,
        width: Int,
        height: Int,
        background: Int,
        face: DrawnFace,
    ) {
        val head = face.head
        val headW = head.width.coerceAtLeast(1)
        val headH = head.height.coerceAtLeast(1)
        val shift = (face.profile * headW * 0.18f)
        fun tone(color: Int): Int = mix(color, background, face.contrastTowardBackground.coerceIn(0f, 1f))
        val skin = tone(face.skin)
        val hair = tone(darkenRgb(face.skin, 0.45f))
        val ear = tone(darkenRgb(face.skin, 0.82f))
        val cx = head.left + headW / 2f + shift
        val cy = head.top + headH / 2f
        val rx = headW / 2f
        val ry = headH / 2f

        fillEllipse(pixels, width, height, cx, head.top + headH * 0.34f, rx * 0.92f, ry * 0.62f, hair)
        fillEllipse(pixels, width, height, head.left + headW * 0.08f, cy, rx * 0.18f, ry * 0.22f, ear)
        fillEllipse(pixels, width, height, head.right - headW * 0.08f, cy, rx * 0.18f, ry * 0.22f, ear)
        fillEllipse(pixels, width, height, cx, cy + headH * 0.04f, rx * 0.78f, ry * 0.86f, skin)

        val eyeY = head.top + headH * 0.42f
        val eyeDx = headW * 0.18f
        drawEye(pixels, width, height, cx - eyeDx, eyeY, headW, headH, tone(0xFFF4F1EA.toInt()), tone(0xFF3A2A22.toInt()))
        drawEye(pixels, width, height, cx + eyeDx, eyeY, headW, headH, tone(0xFFF4F1EA.toInt()), tone(0xFF3A2A22.toInt()))
        stroke(
            pixels, width, height,
            cx - eyeDx - headW * 0.06f, eyeY - headH * 0.08f,
            cx - eyeDx + headW * 0.07f, eyeY - headH * 0.1f,
            tone(0xFF2A211C.toInt()),
        )
        stroke(
            pixels, width, height,
            cx + eyeDx - headW * 0.07f, eyeY - headH * 0.1f,
            cx + eyeDx + headW * 0.06f, eyeY - headH * 0.08f,
            tone(0xFF2A211C.toInt()),
        )
        fillEllipse(
            pixels, width, height,
            cx, head.top + headH * 0.58f,
            headW * 0.045f, headH * 0.12f,
            tone(darkenRgb(face.skin, 0.72f)),
        )
        fillEllipse(
            pixels, width, height,
            cx - headW * 0.035f, head.top + headH * 0.64f,
            headW * 0.03f, headH * 0.02f,
            tone(0xFF6A3A32.toInt()),
        )
        fillEllipse(
            pixels, width, height,
            cx + headW * 0.035f, head.top + headH * 0.64f,
            headW * 0.03f, headH * 0.02f,
            tone(0xFF6A3A32.toInt()),
        )
        fillEllipse(
            pixels, width, height,
            cx, head.top + headH * 0.74f,
            headW * 0.16f, headH * 0.045f,
            tone(0xFF8C3D42.toInt()),
        )

        when (face.occlusion) {
            FaceOcclusion.NONE -> Unit
            FaceOcclusion.MOUTH -> fillRect(
                pixels, width, height,
                (cx - headW * 0.22f).toInt(),
                (head.top + headH * 0.68f).toInt(),
                (cx + headW * 0.22f).toInt(),
                (head.top + headH * 0.82f).toInt(),
                background,
            )
            FaceOcclusion.EYES -> fillRect(
                pixels, width, height,
                (cx - headW * 0.32f).toInt(),
                (eyeY - headH * 0.06f).toInt(),
                (cx + headW * 0.32f).toInt(),
                (eyeY + headH * 0.06f).toInt(),
                background,
            )
        }
    }

    private fun drawEye(
        pixels: IntArray,
        width: Int,
        height: Int,
        cx: Float,
        cy: Float,
        headW: Int,
        headH: Int,
        white: Int,
        pupil: Int,
    ) {
        fillEllipse(pixels, width, height, cx, cy, headW * 0.07f, headH * 0.04f, white)
        fillEllipse(pixels, width, height, cx, cy, headW * 0.028f, headH * 0.02f, pupil)
    }

    private fun fillEllipse(
        pixels: IntArray,
        width: Int,
        height: Int,
        cx: Float,
        cy: Float,
        rx: Float,
        ry: Float,
        color: Int,
    ) {
        if (rx <= 0.5f || ry <= 0.5f) return
        val y0 = (cy - ry).toInt().coerceAtLeast(0)
        val y1 = (cy + ry).toInt().coerceAtMost(height - 1)
        val ryDouble = ry.toDouble()
        val cyDouble = cy.toDouble()
        for (y in y0..y1) {
            val dy = (y - cyDouble) / ryDouble
            val inside = 1.0 - dy * dy
            if (inside <= 0.0) continue
            val dx = rx * sqrt(inside).toFloat()
            val x0 = (cx - dx).toInt().coerceAtLeast(0)
            val x1 = (cx + dx).toInt().coerceAtMost(width - 1)
            var index = y * width + x0
            for (x in x0..x1) {
                pixels[index] = color
                index++
            }
        }
    }

    private fun fillRect(
        pixels: IntArray,
        width: Int,
        height: Int,
        left: Int,
        top: Int,
        right: Int,
        bottom: Int,
        color: Int,
    ) {
        val x0 = left.coerceIn(0, width)
        val x1 = right.coerceIn(0, width)
        val y0 = top.coerceIn(0, height)
        val y1 = bottom.coerceIn(0, height)
        for (y in y0 until y1) {
            var index = y * width + x0
            for (x in x0 until x1) {
                pixels[index] = color
                index++
            }
        }
    }

    private fun stroke(
        pixels: IntArray,
        width: Int,
        height: Int,
        x0: Float,
        y0: Float,
        x1: Float,
        y1: Float,
        color: Int,
    ) {
        val steps = maxOf(kotlin.math.abs(x1 - x0), kotlin.math.abs(y1 - y0)).toInt().coerceAtLeast(1)
        for (step in 0..steps) {
            val t = step.toFloat() / steps
            val x = (x0 + (x1 - x0) * t).toInt()
            val y = (y0 + (y1 - y0) * t).toInt()
            if (x in 0 until width && y in 0 until height) {
                pixels[y * width + x] = color
            }
        }
    }

    private fun mix(from: Int, to: Int, amount: Float): Int {
        if (amount <= 0f) return from
        if (amount >= 1f) return to
        fun channel(shift: Int): Int {
            val start = (from shr shift) and 0xff
            val end = (to shr shift) and 0xff
            return (start + ((end - start) * amount)).toInt().coerceIn(0, 255)
        }
        return (0xff shl 24) or (channel(16) shl 16) or (channel(8) shl 8) or channel(0)
    }

    private fun darkenRgb(color: Int, scale: Float): Int = scaleColor(color, scale)

    private fun scaleColor(color: Int, scale: Float): Int {
        fun channel(shift: Int): Int = (((color shr shift) and 0xff) * scale).toInt().coerceIn(0, 255)
        return (0xff shl 24) or (channel(16) shl 16) or (channel(8) shl 8) or channel(0)
    }

    private fun shiftColor(color: Int, delta: Int): Int {
        fun channel(shift: Int): Int = (((color shr shift) and 0xff) + delta).coerceIn(0, 255)
        return (0xff shl 24) or (channel(16) shl 16) or (channel(8) shl 8) or channel(0)
    }
}
