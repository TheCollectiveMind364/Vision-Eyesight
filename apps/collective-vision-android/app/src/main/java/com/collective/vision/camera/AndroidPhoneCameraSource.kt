package com.collective.vision.camera

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.graphics.Matrix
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
 * DAT sessions, or glasses. Every frame passes the shared face-privacy gate before object
 * detection or the UI receives it. Frames and inference remain on-device.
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
    @Volatile private var lastPrivacyNoticeAt = 0L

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
                analysis.setAnalyzer(cameraExecutor) { image -> analyze(image) }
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
                nv21[offset++] = vPlane.buffer.get(vRowStart + column * vPlane.pixelStride)
                nv21[offset++] = uPlane.buffer.get(uRowStart + column * uPlane.pixelStride)
            }
        }

        val output = WipingByteArrayOutputStream()
        return try {
            val converted = YuvImage(nv21, ImageFormat.NV21, width, height, null)
            check(converted.compressToJpeg(Rect(0, 0, width, height), 90, output)) {
                "Could not convert camera frame to JPEG"
            }
            val bytes = output.toByteArray()
            try {
                BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                    ?: error("Could not decode converted camera frame")
            } finally {
                bytes.fill(0)
            }
        } finally {
            output.wipe()
            nv21.fill(0)
        }
    }

    private fun ImageProxy.toUprightBitmap(): Bitmap {
        val decoded = toNv21Bitmap()
        val rotation = imageInfo.rotationDegrees
        if (rotation % 360 == 0) return decoded
        val matrix = Matrix().apply { postRotate(rotation.toFloat()) }
        val upright = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
        if (upright !== decoded) decoded.recycle()
        return upright
    }

    private fun analyze(image: ImageProxy) {
        try {
            if (closed) return
            val now = SystemClock.uptimeMillis()
            // Bound inference/display work to approximately 5 frames per second.
            if (now - lastFrameAt < 200L) return
            lastFrameAt = now
            val rawBitmap = image.toUprightBitmap()
            val rawPixels = IntArray(rawBitmap.width * rawBitmap.height)
            val decision = try {
                rawBitmap.getPixels(rawPixels, 0, rawBitmap.width, 0, 0, rawBitmap.width, rawBitmap.height)
                DeviceFramePrivacy.gate.release(
                    rawPixels,
                    rawBitmap.width,
                    rawBitmap.height,
                    source = FrameSource.PHONE_PREVIEW,
                    rotationDegrees = FrameOrientation.phoneCameraDegrees(),
                )
            } finally {
                rawPixels.fill(0)
                rawBitmap.recycle()
            }

            val released = decision as? FrameRelease.Released
            if (released == null) {
                val noticeAt = SystemClock.uptimeMillis()
                if (noticeAt - lastPrivacyNoticeAt >= 1_000L) {
                    lastPrivacyNoticeAt = noticeAt
                    onError("Phone-camera frame withheld: face protection did not accept it. The raw frame was not shown or analyzed.")
                }
                return
            }

            val blurredPixels = PreviewFrame.argb(released.frame)
            val blurredBitmap = try {
                Bitmap.createBitmap(
                    blurredPixels,
                    0,
                    released.frame.width,
                    released.frame.width,
                    released.frame.height,
                    Bitmap.Config.ARGB_8888,
                )
            } finally {
                blurredPixels.fill(0)
            }

            val boxes = try {
                detector?.detect(blurredBitmap, now).orEmpty()
            } catch (error: Exception) {
                onError("On-device detection failed: ${error.message ?: "unknown inference error"}")
                emptyList()
            }
            if (!closed) onFrame(blurredBitmap, boxes) else blurredBitmap.recycle()
        } catch (error: Exception) {
            onError("Could not process a phone-camera frame: ${error.message ?: "unsupported frame"}")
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


/** ByteArrayOutputStream whose backing JPEG bytes can be wiped before release. */
private class WipingByteArrayOutputStream : ByteArrayOutputStream() {
    fun wipe() {
        buf.fill(0)
        reset()
    }
}
