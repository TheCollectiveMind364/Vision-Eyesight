package com.collective.vision

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.meta.wearable.dat.core.Wearables
import com.meta.wearable.dat.core.selectors.AutoDeviceSelector
import com.meta.wearable.dat.core.session.DeviceSession
import com.meta.wearable.dat.core.session.DeviceSessionState
import com.meta.wearable.dat.mockdevice.MockDeviceKit
import com.meta.wearable.dat.mockdevice.api.GlassesModel
import kotlinx.coroutines.async
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Exercises DAT registration and the DeviceSession lifecycle with Meta's
 * MockDeviceKit. This is emulator integration coverage, not physical-glasses
 * acceptance and not a camera-frame layout/color validation.
 */
@RunWith(AndroidJUnit4::class)
class MetaDatMockDeviceIntegrationTest {
    @Test
    fun mockDeviceRegistersPairsAndCompletesSessionLifecycle() = runBlocking {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val context = instrumentation.targetContext
        val packageName = context.packageName

        instrumentation.uiAutomation.executeShellCommand(
            "pm grant $packageName android.permission.BLUETOOTH_CONNECT"
        ).close()

        val mockKit = MockDeviceKit.getInstance(context)
        mockKit.enable()
        var session: DeviceSession? = null

        try {
            withTimeout(10_000) {
                Wearables.registrationState.first { it.name == "REGISTERED" }
            }

            val glasses = mockKit.pairGlasses(GlassesModel.RAYBAN_META).getOrThrow()
            glasses.powerOn()
            glasses.unfold()
            glasses.don()

            // MockDevice pairing and the DAT device registry update asynchronously.
            // Wait until DAT publishes the paired device before asking the selector
            // to create a session, otherwise the test can race and report no eligible device.
            withTimeout(10_000) {
                Wearables.devices.first { discoveredDevices -> discoveredDevices.isNotEmpty() }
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

            val stopped = async {
                withTimeout(15_000) {
                    activeSession.state.first { it == DeviceSessionState.STOPPED }
                }
            }
            activeSession.stop()
            assertEquals(DeviceSessionState.STOPPED, stopped.await())
        } finally {
            session?.stop()
            mockKit.disable()
        }
    }
}
