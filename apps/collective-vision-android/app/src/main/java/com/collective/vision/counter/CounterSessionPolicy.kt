package com.collective.vision.counter

/** Foreground practice has a direct camera feed. The glasses and still-photo
 * privacy paths belong to the host and are not changed by this feature.
 */
internal object CounterSessionPolicy {
    const val MAX_LINKS = 24
    const val MAX_QUESTION_BYTES = 240
    const val STALE_PREVIEW_MS = 2000L
    const val START_TIMEOUT_MS = 8000L
    const val READ_TIMEOUT_MS = 15000L
}
