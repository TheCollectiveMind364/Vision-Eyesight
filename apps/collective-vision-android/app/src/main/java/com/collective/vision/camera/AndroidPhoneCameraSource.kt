package com.collective.vision.camera

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.graphics.Rect
import android.graphics.YuvImage
import java.io.ByteArrayOutputStream
import android.os.SystemClock
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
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


    private fun ImageProxy.toNv21Bitmap(): Bitmap {
        require(format == ImageFormat.YUV_420_888) { "Expected YUV_420_888 camera frame" }
        val yPlane = planes[0]
        val uPlane = planes[1]
        val vPlane = planes[2]
        val nv21 = ByteArray(width * height * 3 / 2)
        var offset = 0

        for (row in 0 until height) {
            val rowStart = row * yPlane.rowStride
            for (column in 0 until width) {
                nv21[offset++] = yPlane.buffer.get(rowStart + column * yPlane.pixelStride)
            }
        }

        val chromaHeight = height / 2
        val chromaWidth = width / 2
        for (row in 0 until chromaHeight) {
            val uRowStart = row * uPlane.rowStride
            val vRowStart = row * vPlane.rowStride
            for (column in 0 until chromaWidth) {
                // NV21 stores interleaved V then U chroma samples.
                nv21[offset++] = vPlane.buffer.get(vRowStart + column * vPlane.pixelStride)
                nv21[offset++] = uPlane.buffer.get(uRowStart + column * uPlane.pixelStride)
            }
        }

        val output = ByteArrayOutputStream()
        val converted = YuvImage(nv21, ImageFormat.NV21, width, height, null)
        check(converted.compressToJpeg(Rect(0, 0, width, height), 90, output)) {
            "Could not convert camera frame to JPEG"
        }
        val bytes = output.toByteArray()
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
            ?: error("Could not decode converted camera frame")
    }

    private fun analyze(image: ImageProxy) {
        try {
            if (closed) return
            val now = SystemClock.uptimeMillis()
            // Bound inference/display work to approximately 5 frames per second.
            if (now - lastFrameAt < 200L) return
            lastFrameAt = now
            val bitmap = image.toNv21Bitmap()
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
