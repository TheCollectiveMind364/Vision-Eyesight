package com.collective.vision.camera


internal enum class FaceFixtureDifficulty { STANDARD, HARD }

internal data class FaceFixture(
    val name: String,
    val difficulty: FaceFixtureDifficulty,
    val width: Int,
    val height: Int,
    val pixels: IntArray,
    /** Visible head boxes. A face clipped by the image uses the on-image part. */
    val faces: List<PixelBox>,
    val source: String,
    val licence: String,
)

internal data class CanaryFrame(
    val width: Int,
    val height: Int,
    val pixels: IntArray,
    val expectedFace: PixelBox,
    val source: String,
    val licence: String,
)

/**
 * Synthetic fixture catalog for the recall harness and the startup canary.
 * Every image is produced by [SyntheticFacePainter]. There are no photographs.
 */
internal object SyntheticFaceFixtures {
    fun canaryFrame(): CanaryFrame {
        // Same drawing as fixture standard-0. On an API 36 emulator (CI run
        // 49398809076, 2026-12-14) ML Kit matched that fixture at IoU 0.5.
        // The earlier 320x400 canary drawing was not detected.
        val fixture = frontal(
            name = "canary-standard-0",
            skin = 0xFFF1C6A8.toInt(),
            background = 0xFF8AA0B8.toInt(),
            seed = 20,
            head = PixelBox(16, 8, 124, 148),
        )
        return CanaryFrame(
            width = fixture.width,
            height = fixture.height,
            pixels = fixture.pixels,
            expectedFace = fixture.faces.single(),
            source = fixture.source,
            licence = fixture.licence,
        )
    }

    fun standard(): List<FaceFixture> {
        val skins = intArrayOf(
            0xFFF1C6A8.toInt(),
            0xFFD7A37A.toInt(),
            0xFF8D5A3C.toInt(),
            0xFF4A2C20.toInt(),
        )
        val backgrounds = intArrayOf(
            0xFF8AA0B8.toInt(),
            0xFFC8C2B4.toInt(),
            0xFF6E8B6E.toInt(),
            0xFFE6E2DC.toInt(),
        )
        // 100 separate heads, plus one two-face image. 99% of 102 is just over 100,
        // so a single miss still meets the arithmetic floor and two misses do not.
        val fixtures = ArrayList<FaceFixture>(101)
        for (index in 0 until 100) {
            val left = 16 + (index % 5) * 4
            val top = 8 + ((index / 5) % 5) * 3
            fixtures += frontal(
                name = "standard-$index",
                skin = skins[index % skins.size],
                background = backgrounds[index % backgrounds.size],
                seed = 20 + index,
                head = PixelBox(left, top, left + 108, top + 140),
            )
        }
        fixtures += twoFaces()
        return fixtures
    }

    fun hard(): List<FaceFixture> {
        val named = listOf(
            smallFace(),
            cornerFace(name = "hard-top-left", left = -8, top = -10),
            cornerFace(name = "hard-bottom-right", left = 150, top = 120),
            lowContrast(),
            darkFace(),
            occluded(FaceOcclusion.MOUTH, "hard-mouth-occluded"),
            occluded(FaceOcclusion.EYES, "hard-eyes-occluded"),
            halfOffLeftEdge(),
            profileFace(),
            noisyBackground(),
            similarBackground(),
            wideFrameSmallFace(),
            manySmallFaces(),
            bottomEdgePartial(),
            largeFillingFace(),
            shiftedLowFace(),
        )
        // Extra small, shifted drawings so the 95% floor is not "every image but one".
        val generated = (0 until 24).map { index ->
            val left = 8 + (index % 8) * 12
            val top = 8 + (index % 5) * 10
            placed(
                name = "hard-generated-$index",
                width = 200,
                height = 200,
                head = PixelBox(left, top, left + 28 + (index % 3) * 6, top + 36 + (index % 3) * 8),
                background = if (index % 2 == 0) 0xFFD0CBC3.toInt() else 0xFF7E8C99.toInt(),
                skin = if (index % 2 == 0) 0xFF8D5A3C.toInt() else 0xFFF1C6A8.toInt(),
                contrast = if (index % 4 == 0) 0.45f else 0f,
            )
        }
        return named + generated
    }

    fun all(): List<FaceFixture> = standard() + hard()

    private fun frontal(
        name: String,
        skin: Int,
        background: Int,
        seed: Int,
        head: PixelBox = PixelBox(28, 12, 136, 152),
    ): FaceFixture {
        val width = 160
        val height = 176
        val pixels = SyntheticFacePainter.paint(
            width = width,
            height = height,
            background = background,
            faces = listOf(DrawnFace(head = head, skin = skin)),
            seed = seed,
        )
        return fixture(name, FaceFixtureDifficulty.STANDARD, width, height, pixels, listOf(visible(head, width, height)))
    }

    private fun twoFaces(): FaceFixture {
        val width = 360
        val height = 200
        val left = PixelBox(16, 24, 156, 184)
        val right = PixelBox(190, 20, 340, 186)
        val pixels = SyntheticFacePainter.paint(
            width = width,
            height = height,
            background = 0xFFB7C4CE.toInt(),
            faces = listOf(
                DrawnFace(head = left, skin = 0xFFF1C6A8.toInt()),
                DrawnFace(head = right, skin = 0xFF8D5A3C.toInt()),
            ),
            seed = 3,
        )
        return fixture(
            "standard-two-faces",
            FaceFixtureDifficulty.STANDARD,
            width,
            height,
            pixels,
            listOf(visible(left, width, height), visible(right, width, height)),
        )
    }

    private fun smallFace(): FaceFixture = placed(
        name = "hard-small",
        width = 220,
        height = 220,
        head = PixelBox(96, 96, 114, 120),
        background = 0xFFD9D3C7.toInt(),
    )

    private fun cornerFace(name: String, left: Int, top: Int): FaceFixture {
        val head = PixelBox(left, top, left + 70, top + 90)
        return placed(name, 200, 200, head, 0xFF9BB0C4.toInt())
    }

    private fun lowContrast(): FaceFixture = placed(
        name = "hard-low-contrast",
        width = 192,
        height = 192,
        head = PixelBox(36, 20, 156, 172),
        background = 0xFFC8B8A8.toInt(),
        contrast = 0.72f,
    )

    private fun darkFace(): FaceFixture = placed(
        name = "hard-dark",
        width = 192,
        height = 192,
        head = PixelBox(40, 24, 150, 170),
        background = 0xFF1A1C1F.toInt(),
        skin = 0xFFD7A37A.toInt(),
        darken = 0.35f,
    )

    private fun occluded(occlusion: FaceOcclusion, name: String): FaceFixture {
        val head = PixelBox(36, 18, 156, 174)
        val pixels = SyntheticFacePainter.paint(
            width = 192,
            height = 192,
            background = 0xFF8AA0B8.toInt(),
            faces = listOf(DrawnFace(head = head, occlusion = occlusion)),
            seed = 11,
        )
        return fixture(name, FaceFixtureDifficulty.HARD, 192, 192, pixels, listOf(head))
    }

    private fun halfOffLeftEdge(): FaceFixture {
        val head = PixelBox(-50, 30, 70, 170)
        return placed("hard-half-off-left", 180, 200, head, 0xFFE6E2DC.toInt())
    }

    private fun profileFace(): FaceFixture {
        val head = PixelBox(40, 20, 150, 170)
        val pixels = SyntheticFacePainter.paint(
            width = 192,
            height = 192,
            background = 0xFFC8C2B4.toInt(),
            faces = listOf(DrawnFace(head = head, profile = 0.65f)),
            seed = 13,
        )
        return fixture("hard-profile-shift", FaceFixtureDifficulty.HARD, 192, 192, pixels, listOf(head))
    }

    private fun noisyBackground(): FaceFixture {
        val head = PixelBox(48, 28, 148, 160)
        val pixels = SyntheticFacePainter.paint(
            width = 192,
            height = 192,
            background = 0xFF6E7C86.toInt(),
            faces = listOf(DrawnFace(head = head)),
            noiseAmplitude = 90,
            seed = 99,
        )
        return fixture("hard-noisy-background", FaceFixtureDifficulty.HARD, 192, 192, pixels, listOf(head))
    }

    private fun similarBackground(): FaceFixture = placed(
        name = "hard-similar-background",
        width = 192,
        height = 192,
        head = PixelBox(36, 24, 156, 168),
        background = 0xFFD7A37A.toInt(),
        skin = 0xFFD2B48C.toInt(),
        contrast = 0.35f,
    )

    private fun wideFrameSmallFace(): FaceFixture = placed(
        name = "hard-wide-small",
        width = 320,
        height = 120,
        head = PixelBox(140, 36, 164, 78),
        background = 0xFFEFEAE2.toInt(),
    )

    private fun manySmallFaces(): FaceFixture {
        val width = 240
        val height = 240
        val heads = listOf(
            PixelBox(8, 8, 32, 40),
            PixelBox(180, 12, 208, 48),
            PixelBox(20, 180, 48, 220),
            PixelBox(170, 176, 202, 222),
        )
        val pixels = SyntheticFacePainter.paint(
            width = width,
            height = height,
            background = 0xFFB9C7C0.toInt(),
            faces = heads.mapIndexed { index, head ->
                DrawnFace(head = head, skin = if (index % 2 == 0) 0xFFF1C6A8.toInt() else 0xFF8D5A3C.toInt())
            },
            seed = 17,
        )
        return fixture("hard-four-small", FaceFixtureDifficulty.HARD, width, height, pixels, heads)
    }

    private fun bottomEdgePartial(): FaceFixture {
        val head = PixelBox(40, 130, 150, 250)
        return placed("hard-bottom-edge", 192, 192, head, 0xFF9AA7B2.toInt())
    }

    private fun largeFillingFace(): FaceFixture = placed(
        name = "hard-filling",
        width = 160,
        height = 160,
        head = PixelBox(4, 2, 156, 158),
        background = 0xFF202428.toInt(),
    )

    private fun shiftedLowFace(): FaceFixture = placed(
        name = "hard-low-and-right",
        width = 200,
        height = 200,
        head = PixelBox(90, 100, 180, 190),
        background = 0xFFDAD4CC.toInt(),
        skin = 0xFF4A2C20.toInt(),
    )

    private fun placed(
        name: String,
        width: Int,
        height: Int,
        head: PixelBox,
        background: Int,
        skin: Int = 0xFFD7A37A.toInt(),
        contrast: Float = 0f,
        darken: Float = 1f,
    ): FaceFixture {
        val pixels = SyntheticFacePainter.paint(
            width = width,
            height = height,
            background = background,
            faces = listOf(
                DrawnFace(
                    head = head,
                    skin = skin,
                    contrastTowardBackground = contrast,
                ),
            ),
            seed = name.hashCode(),
            darken = darken,
        )
        return fixture(
            name,
            FaceFixtureDifficulty.HARD,
            width,
            height,
            pixels,
            listOf(visible(head, width, height)),
        )
    }

    private fun visible(head: PixelBox, width: Int, height: Int): PixelBox {
        return clipToImage(head, width, height)
            ?: throw IllegalArgumentException("fixture head does not intersect the image")
    }

    private fun fixture(
        name: String,
        difficulty: FaceFixtureDifficulty,
        width: Int,
        height: Int,
        pixels: IntArray,
        faces: List<PixelBox>,
    ): FaceFixture {
        return FaceFixture(
            name = name,
            difficulty = difficulty,
            width = width,
            height = height,
            pixels = pixels,
            faces = faces,
            source = SyntheticFacePainter.SOURCE,
            licence = SyntheticFacePainter.LICENCE,
        )
    }
}
