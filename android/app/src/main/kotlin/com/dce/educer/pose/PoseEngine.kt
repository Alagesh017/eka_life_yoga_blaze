package com.dce.educer.pose

import android.content.Context
import android.graphics.Bitmap
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarkerResult
import java.io.File
import java.nio.ByteBuffer

class PoseEngine {
    private var landmarker: PoseLandmarker? = null
    private var loadedModelPath: String? = null

    @Volatile
    private var running = false

    val isRunning: Boolean
        get() = running

    @Volatile
    private var inFlight = false

    private var lastTimestampMs = -1L

    /** Matches [timestampMs] from the [detect] call that produced this result. */
    @Volatile
    private var submittedTimestampMs = -1L

    var onLandmarks: ((DoubleArray) -> Unit)? = null
    var onError: ((String) -> Unit)? = null

    fun initialize(context: Context, modelPath: String, preferGpu: Boolean = true) {
        if (landmarker != null && loadedModelPath == modelPath) return
        landmarker?.close()
        landmarker = null
        loadedModelPath = modelPath
        Log.i(TAG, "initialize preferGpu=$preferGpu modelPath=$modelPath")
        val buffer = loadModelFile(modelPath)
            ?: throw IllegalStateException("Pose model file missing: $modelPath")
        landmarker = if (preferGpu) {
            buildLandmarker(context, buffer, Delegate.GPU).also { gpu ->
                if (gpu == null) Log.w(TAG, "GPU PoseLandmarker init failed; trying CPU")
            } ?: buildLandmarker(context, buffer, Delegate.CPU)
        } else {
            buildLandmarker(context, buffer, Delegate.CPU)
        } ?: throw IllegalStateException("Pose model failed to load (GPU and CPU).")
    }

    private fun loadModelFile(path: String): ByteBuffer? {
        val file = File(path)
        Log.i(
            TAG,
            "loadModelFile exists=${file.exists()} canRead=${file.canRead()} " +
                "length=${if (file.isFile) file.length() else -1L} absolutePath=${file.absolutePath}",
        )
        return try {
            val bytes = file.readBytes()
            Log.i(TAG, "loadModelFile read ${bytes.size} bytes")
            val buffer = ByteBuffer.allocateDirect(bytes.size)
            buffer.put(bytes)
            buffer.rewind()
            buffer
        } catch (e: Exception) {
            Log.e(TAG, "loadModelFile failed for $path", e)
            null
        }
    }

    private fun buildLandmarker(
        context: Context,
        modelBuffer: ByteBuffer,
        delegate: Delegate,
    ): PoseLandmarker? {
        return try {
            modelBuffer.rewind()
            val base = BaseOptions.builder()
                .setModelAssetBuffer(modelBuffer)
                .setDelegate(delegate)
                .build()
            val options = PoseLandmarker.PoseLandmarkerOptions.builder()
                .setBaseOptions(base)
                .setRunningMode(RunningMode.LIVE_STREAM)
                .setNumPoses(1)
                .setMinPoseDetectionConfidence(0.5f)
                .setMinPosePresenceConfidence(0.5f)
                .setMinTrackingConfidence(0.5f)
                .setResultListener { result, _ -> handleResult(result) }
                .setErrorListener { e ->
                    inFlight = false
                    onError?.invoke(e.message ?: "PoseLandmarker error")
                }
                .build()
            PoseLandmarker.createFromOptions(context, options).also {
                Log.i(TAG, "Pose landmarker ready (${delegate.name})")
            }
        } catch (e: Exception) {
            Log.e(TAG, "PoseLandmarker createFromOptions failed delegate=${delegate.name}", e)
            null
        }
    }

    fun start() {
        running = true
        inFlight = false
    }

    fun stop() {
        running = false
        inFlight = false
    }

    fun dispose() {
        running = false
        landmarker?.close()
        landmarker = null
        loadedModelPath = null
    }

    fun detect(bitmap: Bitmap, timestampMs: Long) {
        if (!running || landmarker == null) return
        if (inFlight) {
            if (!bitmap.isRecycled) bitmap.recycle()
            return
        }
        if (timestampMs <= lastTimestampMs) {
            if (!bitmap.isRecycled) bitmap.recycle()
            return
        }
        lastTimestampMs = timestampMs
        submittedTimestampMs = timestampMs
        inFlight = true
        try {
            val mpImage = BitmapImageBuilder(bitmap).build()
            landmarker?.detectAsync(mpImage, timestampMs)
        } catch (e: Exception) {
            inFlight = false
            onError?.invoke(e.message ?: "detect failed")
        } finally {
            if (!bitmap.isRecycled) bitmap.recycle()
        }
    }

    private fun handleResult(result: PoseLandmarkerResult) {
        inFlight = false
        if (!running) return
        val poses = result.landmarks()
        val ts = submittedTimestampMs.toDouble()
        if (poses.isEmpty() || poses[0].isEmpty()) {
            onLandmarks?.invoke(doubleArrayOf(ts))
            return
        }
        val pose = poses[0]
        val out = DoubleArray(1 + pose.size * 5)
        out[0] = ts
        var i = 1
        for (lm in pose) {
            out[i++] = lm.x().toDouble()
            out[i++] = lm.y().toDouble()
            out[i++] = lm.z().toDouble()
            out[i++] = lm.visibility().orElse(0f).toDouble()
            out[i++] = lm.presence().orElse(0f).toDouble()
        }
        onLandmarks?.invoke(out)
    }

    companion object {
        private const val TAG = "PoseEngine"
    }
}