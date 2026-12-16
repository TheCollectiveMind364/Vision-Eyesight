package com.collective.vision.camera

import java.util.concurrent.CancellationException
import java.util.concurrent.ExecutionException
import java.util.concurrent.TimeoutException
import org.junit.Assert.assertTrue
import org.junit.Test

class MlKitFailureMappingTest {
    @Test
    fun timeoutIsDiscardedAsATimeout() {
        assertTrue(mapMlKitFailure(TimeoutException("late")) is FaceGateTimeoutException)
    }

    @Test
    fun cancellationAndInterruptionDoNotReturnAFrame() {
        assertTrue(mapMlKitFailure(CancellationException("cancelled")) is FaceGateCancelledException)
        assertTrue(mapMlKitFailure(InterruptedException("interrupted")) is FaceGateCancelledException)
        val wrapped = ExecutionException(CancellationException("task"))
        assertTrue(mapMlKitFailure(wrapped) is FaceGateCancelledException)
    }

    @Test
    fun otherDetectorErrorsAndAMissingLibraryAreFailClosed() {
        assertTrue(mapMlKitFailure(IllegalStateException("detector")) is FaceGateDetectException)
        assertTrue(mapMlKitFailure(ExecutionException(IllegalStateException("failed"))) is FaceGateDetectException)
        assertTrue(mapMlKitFailure(UnsatisfiedLinkError("face lib")) is FaceGateNotReadyException)
        assertTrue(mapMlKitFailure(FaceGateNotReadyException()) is FaceGateNotReadyException)
    }
}
