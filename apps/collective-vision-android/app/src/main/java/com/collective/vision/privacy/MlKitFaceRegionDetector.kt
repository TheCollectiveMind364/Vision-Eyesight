package com.collective.vision.privacy

import android.graphics.Bitmap
import android.graphics.Rect
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetector
import com.google.mlkit.vision.face.FaceDetectorOptions
import java.io.Closeable
import java.util.concurrent.TimeUnit

/**
 * Bundled ML Kit face detection. The unbundled Play-services model is not used,
 * so weights are not downloaded on the frame path. Only bounding boxes are read.
 * Landmarks, contours, classification, and tracking are off.
 *
 * ML Kit's terms still allow performance metrics to be sent. This SDK has no
 * public switch to turn that channel off. Frames and face results are not
 * uploaded by this class. FramePrivacyGate is the only caller.
 */
class MlKitFaceRegionDetector : OnDeviceFaceDetector, Closeable {
    private val client: FaceDetector = FaceDetection.getClient(
        FaceDetectorOptions.Builder()
            .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_FAST)
            .setLandmarkMode(FaceDetectorOptions.LANDMARK_MODE_NONE)
            .setClassificationMode(FaceDetectorOptions.CLASSIFICATION_MODE_NONE)
            .setContourMode(FaceDetectorOptions.CONTOUR_MODE_NONE)
            .setMinFaceSize(MIN_FACE_SIZE)
            .build(),
    )

    override fun detect(frame: RawFrame): List<Rect> {
        val bitmap = Bitmap.createBitmap(frame.argb, frame.width, frame.height, Bitmap.Config.ARGB_8888)
        try {
            val image = InputImage.fromBitmap(bitmap, 0)
            val faces = Tasks.await(client.process(image), DETECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
            return faces.map { it.boundingBox }
        } finally {
            bitmap.recycle()
        }
    }

    override fun close() {
        client.close()
    }

    private companion object {
        /**
         * Below the previous 0.05 setting so smaller faces are eligible.
         * FAST is the live-path mode: Google describes ACCURATE as the slower
         * alternative, and a detection that misses the 50 ms budget withholds
         * the frame. No device timing of ACCURATE versus FAST has been recorded.
         * Recall still has to be measured on a licensed photographic fixture
         * before any distribution.
         */
        const val MIN_FACE_SIZE = 0.03f
        /**
         * Gives one detection time to return boxes. The 50 ms live budget is
         * enforced by LiveFramePipeline, which withholds the frame when accept
         * runs long. Cutting the detector off at 50 ms turns a slow success
         * into an exception before those boxes exist.
         */
        const val DETECT_TIMEOUT_MS = 2_000L
    }
}
