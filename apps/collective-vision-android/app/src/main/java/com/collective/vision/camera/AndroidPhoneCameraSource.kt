package com.collective.vision.camera

import android.content.Context
import android.graphics.Bitmap
import android.os.SystemClock
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.toBitmap
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.lifecycle.LifecycleOwner
import androidx.core.content.ContextCompat
import com.collective.vision.vision.DetectedObjectBox
import com.collective.vision.vision.EfficientDetLiteObjectDetector
import java.io.Closeable
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Phone-camera source for Android. It has no dependency on Meta registration, Bluetooth,
 * DAT sessions, or glasses. Frames and inference remain on-device.
 *
 * General COCO categories are surfaced for diagnostics only; callers must resolve a SKU
 * with barcode/OCR/catalog evidence before creating any inventory observation.
 */
internal class AndroidPhoneCameraSource(
    context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val onFrame: (Bitmap, List<DetectedObjectBox>) -> Unit,
    private val onError: (String) -> Unit,
) : Closeable {
    private val appContext = context.applicationContext
    private val cameraExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private var provider: ProcessCameraProvider? = null
    private var detector: EfficientDetLiteObjectDetector? = null
    @Volatile private var closed = false
    @Volatile private var lastFrameAt = 0L

    fun start() {
        try {
            detector = EfficientDetLiteObjectDetector(appContext)
        } catch (error: Exception) {
            onError("Object detector unavailable: ${error.message ?: "model asset missing"}. Camera preview can still run.")
        }

        val providerFuture = ProcessCameraProvider.getInstance(appContext)
        providerFuture.addListener({
            if (closed) return@addListener
            try {
                val cameraProvider = providerFuture.get()
                provider = cameraProvider
                val analysis = ImageAnalysis.Builder()
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                    .setTargetResolution(android.util.Size(640, 480))
                    .build()
                analysis.setAnalyzer(cameraExecutor) { image ->
                    analyze(image)
                }
                cameraProvider.unbindAll()
                cameraProvider.bindToLifecycle(
                    lifecycleOwner,
                    CameraSelector.DEFAULT_BACK_CAMERA,
                    analysis,
                )
            } catch (error: Exception) {
                onError("Could not start the Android phone camera: ${error.message ?: "unknown camera error"}")
            }
        }, ContextCompat.getMainExecutor(appContext))
    }

    private fun analyze(image: ImageProxy) {
        try {
            if (closed) return
            val now = SystemClock.uptimeMillis()
            // Bound inference/display work to approximately 5 frames per second.
            if (now - lastFrameAt < 200L) return
            lastFrameAt = now
            val bitmap = image.toBitmap()
            val boxes = try {
                detector?.detect(bitmap, now).orEmpty()
            } catch (error: Exception) {
                onError("On-device detection failed: ${error.message ?: "unknown inference error"}")
                emptyList()
            }
            if (!closed) onFrame(bitmap, boxes) else bitmap.recycle()
        } catch (error: Exception) {
            onError("Could not decode a phone-camera frame: ${error.message ?: "unsupported frame"}")
        } finally {
            image.close()
        }
    }

    override fun close() {
        if (closed) return
        closed = true
        provider?.unbindAll()
        provider = null
        detector?.close()
        detector = null
        cameraExecutor.shutdownNow()
    }
}
