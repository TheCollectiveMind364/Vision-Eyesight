package com.collective.vision.session

import org.junit.Assert.assertEquals
import org.junit.Test

class VisionSessionStateTest {
    @Test
    fun followsApprovedLifecycleInOrder() {
        var state: VisionSessionState = VisionSessionState.Disconnected
        state = reduceVisionSession(state, VisionSessionEvent.DeviceConnected)
        assertEquals(VisionSessionState.Connected, state)
        state = reduceVisionSession(state, VisionSessionEvent.SessionStarted)
        assertEquals(VisionSessionState.SessionActive, state)
        state = reduceVisionSession(state, VisionSessionEvent.PreviewStarted)
        assertEquals(VisionSessionState.PreviewActive, state)
        state = reduceVisionSession(state, VisionSessionEvent.PreviewStopped)
        assertEquals(VisionSessionState.SessionActive, state)
        state = reduceVisionSession(state, VisionSessionEvent.SessionEnded)
        assertEquals(VisionSessionState.Connected, state)
        state = reduceVisionSession(state, VisionSessionEvent.DeviceDisconnected)
        assertEquals(VisionSessionState.Disconnected, state)
    }

    @Test
    fun invalidTransitionsLeaveStateUnchanged() {
        val cases = listOf(
            VisionSessionState.Disconnected to VisionSessionEvent.SessionStarted,
            VisionSessionState.Disconnected to VisionSessionEvent.PreviewStarted,
            VisionSessionState.Connected to VisionSessionEvent.PreviewStarted,
            VisionSessionState.Connected to VisionSessionEvent.SessionEnded,
            VisionSessionState.SessionActive to VisionSessionEvent.DeviceDisconnected,
            VisionSessionState.SessionActive to VisionSessionEvent.PreviewStopped,
            VisionSessionState.PreviewActive to VisionSessionEvent.SessionStarted,
            VisionSessionState.PreviewActive to VisionSessionEvent.SessionEnded,
            VisionSessionState.PreviewActive to VisionSessionEvent.DeviceDisconnected,
            VisionSessionState.Disconnected to VisionSessionEvent.DeviceDisconnected
        )
        cases.forEach { (initial, event) ->
            assertEquals(initial, reduceVisionSession(initial, event))
        }
    }


    @Test
    fun failedStateCanBeExplicitlyResetForRetry() {
        val failed = reduceVisionSession(
            VisionSessionState.Connected,
            VisionSessionEvent.OperationFailed("Device unavailable")
        )
        assertEquals(
            VisionSessionState.Disconnected,
            reduceVisionSession(failed, VisionSessionEvent.ResetAfterFailure)
        )
    }

    @Test
    fun resetDoesNotChangeHealthyState() {
        val healthyStates = listOf(
            VisionSessionState.Disconnected,
            VisionSessionState.Connected,
            VisionSessionState.SessionActive,
            VisionSessionState.PreviewActive
        )
        healthyStates.forEach { state ->
            assertEquals(state, reduceVisionSession(state, VisionSessionEvent.ResetAfterFailure))
        }
    }

    @Test
    fun operationFailureIsExplicit() {
        assertEquals(
            VisionSessionState.Failed("Device unavailable"),
            reduceVisionSession(
                VisionSessionState.Connected,
                VisionSessionEvent.OperationFailed("Device unavailable")
            )
        )
    }
}


class MetaSessionStateMappingTest {
    @Test
    fun mapsEveryKnownDatSessionState() {
        assertEquals(VisionSessionUiState.Connecting, com.meta.wearable.dat.core.session.DeviceSessionState.STARTING.toVisionSessionUiState())
        assertEquals(VisionSessionUiState.Active, com.meta.wearable.dat.core.session.DeviceSessionState.STARTED.toVisionSessionUiState())
        assertEquals(VisionSessionUiState.Paused, com.meta.wearable.dat.core.session.DeviceSessionState.PAUSED.toVisionSessionUiState())
        assertEquals(VisionSessionUiState.Stopping, com.meta.wearable.dat.core.session.DeviceSessionState.STOPPING.toVisionSessionUiState())
        assertEquals(VisionSessionUiState.Disconnected, com.meta.wearable.dat.core.session.DeviceSessionState.STOPPED.toVisionSessionUiState())
    }

    @Test
    fun sessionLabelsAreNotUsedAsLifecycleState() {
        assertEquals("Session active", VisionSessionUiState.Active.label)
        assertEquals("Session paused by device", VisionSessionUiState.Paused.label)
    }
}
