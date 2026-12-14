package com.collective.vision.camera

import android.graphics.Bitmap
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetector
import com.google.mlkit.vision.face.FaceDetectorOptions
import java.util.concurrent.ExecutionException
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException

/**
 * Maps a detector failure onto the gate's fail-closed exceptions.
 * A timeout or cancellation means the late result is not used.
 * A missing detector or a native-library failure is not-ready.
 */
internal fun mapMlKitFailure(error: Throwable): Exception = when (error) {
    is FaceGateNotReadyException -> error
    is FaceGateTimeoutException -> error
    is FaceGateCancelledException -> error
    is FaceGateDetectException -> error
    is TimeoutException -> FaceGateTimeoutException()
    is InterruptedException -> FaceGateCancelledException()
    is java.util.concurrent.CancellationException -> FaceGateCancelledException()
    is ExecutionException -> mapMlKitFailure(error.cause ?: FaceGateDetectException())
    is UnsatisfiedLinkError -> FaceGateNotReadyException()
    else -> FaceGateDetectException()
}

/**
 * Bundled ML Kit face detector (`com.google.mlkit:face-detection`). The model ships
 * in the APK. This is not the unbundled Play services face detector.
 *
 * Fast mode, no landmarks, no classification. Only bounding boxes are read, and
 * they are copied into plain rects. The bitmap exists until the current detection
 * task finishes, then it is recycled. Boxes are not stored on this object.
 *
 * Google documents that ML Kit can send usage metrics, not images, to Google.
 * This class does not add a network call of its own and does not remove that
 * telemetry. The removal decision is still open with the owner.
 */
internal class MlKitBundledFaceFinder : FaceBoxFinder {
    private val detector: FaceDetector? = try {
        val options = FaceDetectorOptions.Builder()
            .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_FAST)
            .setLandmarkMode(FaceDetectorOptions.LANDMARK_MODE_NONE)
            .setClassificationMode(FaceDetectorOptions.CLASSIFICATION_MODE_NONE)
            .setMinFaceSize(MIN_FACE_SIZE_RATIO)
            .build()
        FaceDetection.getClient(options)
    } catch (error: Throwable) {
        null
    }

    @Volatile
    private var busy = false

    override fun findFaces(
        pixels: IntArray,
        width: Int,
        height: Int,
        rotationDegrees: Int,
        timeoutMs: Long,
    ): List<PixelBox> {
        val detector = detector ?: throw FaceGateNotReadyException()
        val rotation = try {
            normalizeRotation(rotationDegrees)
        } catch (error: IllegalArgumentException) {
            throw FaceGateDetectException()
        }
        if (width <= 0 || height <= 0 || pixels.size != width * height) {
            throw FaceGateDetectException()
        }
        if (busy) throw FaceGateNotReadyException()
        busy = true
        var handedOff = false
        val bitmap = try {
            Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
        } catch (error: Throwable) {
            busy = false
            throw mapMlKitFailure(error)
        }
        try {
            val image = InputImage.fromBitmap(bitmap, rotation)
            val task = detector.process(image)
            handedOff = true
            // Completion only recycles the bitmap. It does not publish boxes.
            // If await times out, this listener still drops the bitmap and the
            // boxes from that late completion are never read.
            task.addOnCompleteListener {
                bitmap.recycle()
                busy = false
            }
            try {
                val faces = Tasks.await(task, timeoutMs, TimeUnit.MILLISECONDS)
                return faces.map { face ->
                    val box = face.boundingBox
                    mapUprightBoxToSource(
                        PixelBox(box.left, box.top, box.right, box.bottom),
                        width,
                        height,
                        rotation,
                    )
                }
            } catch (error: Throwable) {
                if (error is InterruptedException) Thread.currentThread().interrupt()
                throw mapMlKitFailure(error)
            }
        } finally {
            if (!handedOff) {
                bitmap.recycle()
                busy = false
            }
        }
    }
}
