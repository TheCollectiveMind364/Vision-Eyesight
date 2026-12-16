package com.collective.vision.camera

/**
 * Process-wide gate. Glasses preview and label-photo OCR both call [gate].
 * There is no second blur implementation.
 */
internal object DeviceFramePrivacy {
    val gate: FramePrivacyGate by lazy {
        FramePrivacyGate(
            finder = MlKitBundledFaceFinder(),
            canary = SyntheticFaceFixtures.canaryFrame(),
        )
    }
}
