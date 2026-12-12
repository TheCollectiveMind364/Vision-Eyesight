/*
 * Collective Vision — provider-neutral session state foundation.
 *
 * This file intentionally contains no Meta DAT calls. The Meta adapter must be
 * implemented against the current official CameraAccess sample and SDK version.
 */

package com.collective.vision.session

sealed interface VisionSessionState {
    data object Disconnected : VisionSessionState
    data object Connected : VisionSessionState
    data object SessionActive : VisionSessionState
    data object PreviewActive : VisionSessionState
    data class Failed(val message: String) : VisionSessionState
}

sealed interface VisionSessionEvent {
    data object DeviceConnected : VisionSessionEvent
    data object DeviceDisconnected : VisionSessionEvent
    data object SessionStarted : VisionSessionEvent
    data object SessionEnded : VisionSessionEvent
    data object PreviewStarted : VisionSessionEvent
    data object PreviewStopped : VisionSessionEvent
    data object ResetAfterFailure : VisionSessionEvent
    data class OperationFailed(val message: String) : VisionSessionEvent
}

/**
 * Pure state reducer. Invalid lifecycle events leave the current state unchanged.
 *
 * Required order:
 * Disconnected -> Connected -> SessionActive -> PreviewActive
 * PreviewActive -> SessionActive -> Connected -> Disconnected
 */
fun reduceVisionSession(
    current: VisionSessionState,
    event: VisionSessionEvent,
): VisionSessionState = when (event) {
    VisionSessionEvent.DeviceConnected ->
        if (current == VisionSessionState.Disconnected) VisionSessionState.Connected else current

    VisionSessionEvent.DeviceDisconnected ->
        if (current == VisionSessionState.Connected) VisionSessionState.Disconnected else current

    VisionSessionEvent.SessionStarted ->
        if (current == VisionSessionState.Connected) VisionSessionState.SessionActive else current

    VisionSessionEvent.SessionEnded ->
        if (current == VisionSessionState.SessionActive) VisionSessionState.Connected else current

    VisionSessionEvent.PreviewStarted ->
        if (current == VisionSessionState.SessionActive) VisionSessionState.PreviewActive else current

    VisionSessionEvent.PreviewStopped ->
        if (current == VisionSessionState.PreviewActive) VisionSessionState.SessionActive else current

    VisionSessionEvent.ResetAfterFailure ->
        if (current is VisionSessionState.Failed) VisionSessionState.Disconnected else current

    is VisionSessionEvent.OperationFailed ->
        VisionSessionState.Failed(event.message)
}
