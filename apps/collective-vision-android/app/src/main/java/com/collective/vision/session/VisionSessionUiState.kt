package com.collective.vision.session

import com.meta.wearable.dat.core.session.DeviceSessionState

/**
 * UI-facing session state. The DAT state flow is the source of truth; labels are
 * presentation only and are never used to decide whether an operation is allowed.
 */
enum class VisionSessionUiState(val label: String) {
    Disconnected("Not connected"),
    Connecting("Connecting"),
    Active("Session active"),
    Paused("Session paused by device"),
    Stopping("Closing session"),
    Failed("Session error"),
}

fun DeviceSessionState.toVisionSessionUiState(): VisionSessionUiState = when (this) {
    DeviceSessionState.STARTING -> VisionSessionUiState.Connecting
    DeviceSessionState.STARTED -> VisionSessionUiState.Active
    DeviceSessionState.PAUSED -> VisionSessionUiState.Paused
    DeviceSessionState.STOPPING -> VisionSessionUiState.Stopping
    DeviceSessionState.STOPPED -> VisionSessionUiState.Disconnected
    else -> VisionSessionUiState.Failed
}
