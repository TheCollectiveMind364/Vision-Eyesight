package com.collective.vision.camera

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Test

class FramePathCoverageTest {
    @Test
    fun handsetCameraAndObjectDetectorAreBehindThePrivacyGate() {
        val paths = androidFramePaths().associateBy { it.id }
        assertEquals(FramePathStatus.GATED, paths["phone-camera"]?.status)
        assertEquals(FramePathStatus.GATED, paths["object-detector"]?.status)
        assertNotNull(paths["phone-camera"]?.note?.takeIf { it.contains("FramePrivacyGate") })
        assertNotNull(paths["object-detector"]?.note?.takeIf { it.contains("blurred") })
    }
}
