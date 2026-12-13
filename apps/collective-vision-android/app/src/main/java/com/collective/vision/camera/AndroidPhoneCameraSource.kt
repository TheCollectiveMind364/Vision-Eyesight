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
import com.collective.vision.inventory.DetectionTrackAssociator
import com.collective.vision.inventory.NormalizedObjectBounds
import com.collective.vision.privacy.FrameSource
import com.collective.vision.privacy.LiveFramePipeline
import com.collective.vision.privacy.RawFrame
import com.collective.vision.privacy.ReleasedFrame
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
 *
 * Every decoded frame is submitted to FramePrivacyGate through [pipeline] before
 * preview, EfficientDet, OCR, or barcode. A withheld frame is not shown.
 */
internal class AndroidPhoneCameraSource(
    context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val onFrame: (ReleasedFrame, List<DetectedObjectBox>) -> Unit,
    private val onError: (String) -> Unit,
    private val onWithheld: () -> Unit,
    private val pipeline: LiveFramePipeline,
    private val onReview: (String) -> Unit = {},
) : Closeable {
    private val appContext = context.applicationContext
    private val cameraExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private var provider: ProcessCameraProvider? = null
    private var detector: EfficientDetLiteObjectDetector? = null
    @Volatile private var closed = false
    @Volatile private var lastFrameAt = 0L
    @Volatile private var reportedWithhold = false
    private val associator = DetectionTrackAssociator()
    private var associationFrame = 0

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
                // #93 uses the fixed rear camera. This source does not add a front camera
                // or a landscape layout. Rotation is applied before FramePrivacyGate.
                // No handset test is claimed.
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
        var raw: Bitmap? = null
        try {
            if (closed) return
            val now = SystemClock.uptimeMillis()
            // Bound inference/display work to approximately 5 frames per second.
            if (now - lastFrameAt < 200L) return
            lastFrameAt = now
            raw = image.toNv21Bitmap()
            val width = raw.width
            val height = raw.height
            val pixels = IntArray(width * height)
            raw.getPixels(pixels, 0, width, 0, 0, width, height)
            raw.recycle()
            raw = null
            val rotation = image.imageInfo.rotationDegrees
            if (rotation != 0 && rotation != 90 && rotation != 180 && rotation != 270) {
                pixels.fill(0)
                onWithheld()
                return
            }
            val upright = FrameGeometry.upright(pixels, width, height, rotation, mirrorHorizontally = false)
            pixels.fill(0)
            var boxes = emptyList<DetectedObjectBox>()
            var shown: ReleasedFrame? = null
            pipeline.submit(
                RawFrame(upright.width, upright.height, upright.pixels, FrameSource.PHONE_CAMERA),
                preview = { shown = it },
                detectObjects = { frame ->
                    boxes = try {
                        detector?.detect(frame, now).orEmpty()
                    } catch (error: Exception) {
                        onError("On-device detection failed: ${error.message ?: "unknown inference error"}")
                        emptyList()
                    }
                },
                readText = { _ -> },
                readBarcode = { _ -> },
            )
            upright.pixels.fill(0)
            val frame = shown
            if (frame == null) {
                if (!reportedWithhold) {
                    reportedWithhold = true
                    onError("Face protection withheld a camera frame. The raw frame was not shown or analyzed.")
                }
                onWithheld()
                return
            }
            reportedWithhold = false
            associationFrame += 1
            val associations = associator.observe(
                associationFrame,
                boxes.map {
                    DetectionTrackAssociator.Box(
                        it.category,
                        NormalizedObjectBounds(it.left, it.top, it.width, it.height),
                        it.confidence,
                    )
                },
                emptyList(),
            )
            val diagnostics = boxes.filter { it.category != DetectionTrackAssociator.PERSON }
            val review = associations.mapNotNull { it.reviewText() }.distinct().joinToString(" · ")
            if (!closed) {
                onFrame(frame, diagnostics)
                if (review.isNotEmpty()) onReview(review)
            }
        } catch (error: Exception) {
            raw?.let { if (!it.isRecycled) it.recycle() }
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
