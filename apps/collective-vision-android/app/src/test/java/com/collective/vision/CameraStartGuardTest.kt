package com.collective.vision

import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CameraStartGuardTest {
    @Test
    fun rejectsSecondStartWhileFirstRequestIsPending() {
        val guard = CameraStartGuard()
        val first = guard.tryAcquire()
        assertNotNull(first)
        assertNull(guard.tryAcquire())
        assertTrue(guard.isCurrent(first!!))
    }

    @Test
    fun permitsRetryAfterRequestFinishes() {
        val guard = CameraStartGuard()
        val first = guard.tryAcquire()!!
        assertTrue(guard.release(first))
        assertFalse(guard.isCurrent(first))
        assertNotNull(guard.tryAcquire())
    }

    @Test
    fun cancellationInvalidatesOldTokenAndAllowsNewAttempt() {
        val guard = CameraStartGuard()
        val oldToken = guard.tryAcquire()!!
        guard.cancel()
        val newToken = guard.tryAcquire()!!

        assertFalse(guard.isCurrent(oldToken))
        assertTrue(guard.isCurrent(newToken))
        assertFalse(guard.release(oldToken))
        assertTrue(guard.isCurrent(newToken))
    }

    @Test
    fun releaseIsSafeWhenAlreadyReleased() {
        val guard = CameraStartGuard()
        val token = guard.tryAcquire()!!
        assertTrue(guard.release(token))
        assertFalse(guard.release(token))
        assertNotNull(guard.tryAcquire())
    }
}
