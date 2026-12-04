package com.collective.vision

/**
 * Prevents overlapping asynchronous camera permission/configuration/start requests.
 * Call acquire/release from the activity's main thread.
 */
internal class CameraStartGuard {
    var isHeld: Boolean = false
        private set

    fun tryAcquire(): Boolean {
        if (isHeld) return false
        isHeld = true
        return true
    }

    fun release() {
        isHeld = false
    }
}
