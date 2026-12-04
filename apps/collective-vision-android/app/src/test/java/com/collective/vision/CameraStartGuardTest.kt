package com.collective.vision

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class CameraStartGuardTest {
    @Test
    fun rejectsSecondStartWhileFirstRequestIsPending() {
        val guard = CameraStartGuard()

        assertTrue(guard.tryAcquire())
        assertFalse(guard.tryAcquire())
        assertTrue(guard.isHeld)
    }

    @Test
    fun permitsRetryAfterRequestFinishes() {
        val guard = CameraStartGuard()

        assertTrue(guard.tryAcquire())
        guard.release()

        assertFalse(guard.isHeld)
        assertTrue(guard.tryAcquire())
    }

    @Test
    fun releaseIsSafeWhenAlreadyReleased() {
        val guard = CameraStartGuard()

        guard.release()
        guard.release()

        assertTrue(guard.tryAcquire())
    }
}
