package com.collective.vision

import android.net.Uri
import android.util.Base64
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.collective.vision.camera.I420FrameConverter
import com.meta.wearable.dat.camera.addCamera
import com.meta.wearable.dat.camera.types.StreamConfiguration
import com.meta.wearable.dat.camera.types.StreamState
import com.meta.wearable.dat.camera.types.VideoQuality
import com.meta.wearable.dat.core.Wearables
import com.meta.wearable.dat.core.selectors.AutoDeviceSelector
import com.meta.wearable.dat.core.session.DeviceSession
import com.meta.wearable.dat.core.session.DeviceSessionState
import com.meta.wearable.dat.mockdevice.MockDeviceKit
import com.meta.wearable.dat.mockdevice.api.GlassesModel
import java.io.File
import kotlinx.coroutines.async
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Exercises DAT registration, session lifecycle, camera attachment, video frame
 * delivery, and the app's strict raw-frame decoder using Meta MockDeviceKit.
 * This is emulator integration coverage, not physical-glasses acceptance.
 */
@RunWith(AndroidJUnit4::class)
class MetaDatMockDeviceIntegrationTest {
    @Test
    fun mockDeviceRegistersPairsStreamsFramesAndCompletesLifecycle() = runBlocking {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val context = instrumentation.targetContext
        val packageName = context.packageName

        instrumentation.uiAutomation.executeShellCommand(
            "pm grant $packageName android.permission.BLUETOOTH_CONNECT"
        ).close()

        val mockKit = MockDeviceKit.getInstance(context)
        mockKit.enable()
        var session: DeviceSession? = null
        var attachedCamera: com.meta.wearable.dat.camera.Camera? = null

        try {
            withTimeout(10_000) {
                Wearables.registrationState.first { it.name == "REGISTERED" }
            }

            val glasses = mockKit.pairGlasses(GlassesModel.RAYBAN_META).getOrThrow()
            glasses.powerOn()
            glasses.unfold()
            glasses.don()

            val encodedFeed = instrumentation.context.assets
                .open("mock-camera-feed.mp4.b64")
                .bufferedReader()
                .use { it.readText() }
            val feedFile = File(context.cacheDir, "mock-camera-feed.mp4")
            feedFile.writeBytes(Base64.decode(encodedFeed, Base64.DEFAULT))
            glasses.services.camera.setCameraFeed(Uri.fromFile(feedFile))

            withTimeout(10_000) {
                Wearables.devices.first { devices -> devices.isNotEmpty() }
            }

            val activeSession = Wearables.createSession(AutoDeviceSelector()).getOrThrow()
            session = activeSession

            val started = async {
                withTimeout(15_000) {
                    activeSession.state.first { it == DeviceSessionState.STARTED }
                }
            }
            activeSession.start()
            assertEquals(DeviceSessionState.STARTED, started.await())

            val camera = activeSession.addCamera(
                StreamConfiguration(videoQuality = VideoQuality.LOW, frameRate = 15),
            ).getOrThrow()
            attachedCamera = camera
            // Capture the stream handle before teardown. The DAT Camera wrapper
            // intentionally rejects stream access after Camera.stop().
            val cameraStream = camera.stream

            val firstFrame = async {
                withTimeout(15_000) { cameraStream.videoStream.first() }
            }
            val streaming = async {
                withTimeout(15_000) {
                    cameraStream.state.first { it == StreamState.STREAMING }
                }
            }
            cameraStream.start().getOrThrow()
            assertEquals(StreamState.STREAMING, streaming.await())

            val frame = firstFrame.await()
            assertTrue("DAT frame dimensions must be positive", frame.width > 0 && frame.height > 0)
            val pixels = I420FrameConverter().toArgb(frame.width, frame.height, frame.buffer)
            assertNotNull(
                "MockDevice DAT frame must match the app's supported I420 layout",
                pixels,
            )
            assertEquals(frame.width * frame.height, pixels!!.size)
            val release = com.collective.vision.privacy.FramePrivacyGate(detector = null).accept(
                com.collective.vision.privacy.RawFrame(
                    frame.width,
                    frame.height,
                    pixels.copyOf(),
                    com.collective.vision.privacy.FrameSource.META_GLASSES,
                )
            )
            assertTrue(release is com.collective.vision.privacy.FrameRelease.Withheld)

            val stopped = async {
                withTimeout(15_000) {
                    cameraStream.state.first {
                        it == StreamState.STOPPED || it == StreamState.CLOSED
                    }
                }
            }
            camera.stop()
            attachedCamera = null
            val cameraTerminalState = stopped.await()
            assertTrue(
                "Camera must report a terminal state after stop",
                cameraTerminalState == StreamState.STOPPED || cameraTerminalState == StreamState.CLOSED,
            )

            val sessionStopped = async {
                withTimeout(15_000) {
                    activeSession.state.first { it == DeviceSessionState.STOPPED }
                }
            }
            activeSession.stop()
            assertEquals(DeviceSessionState.STOPPED, sessionStopped.await())
        } finally {
            attachedCamera?.stop()
            session?.stop()
            mockKit.disable()
        }
    }
}
