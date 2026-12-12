package com.collective.vision

/**
 * Identifies each asynchronous camera-start attempt. Cancelling an attempt invalidates
 * its token so late permission or camera callbacks cannot affect a later retry.
 * All calls are made from the activity's main thread.
 */
internal class CameraStartGuard {
    private var generation: Long = 0
    private var activeToken: Long? = null

    fun tryAcquire(): Long? {
        if (activeToken != null) return null
        generation += 1
        return generation.also { activeToken = it }
    }

    fun isCurrent(token: Long): Boolean = activeToken == token

    fun release(token: Long): Boolean {
        if (!isCurrent(token)) return false
        activeToken = null
        return true
    }

    fun cancel() {
        generation += 1
        activeToken = null
    }
}
