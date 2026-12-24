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

class PoseEngine(
    private val mainHandler: android.os.Handler = android.os.Handler(
        android.os.Looper.getMainLooper(),
    ),
) {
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

    /** Kept alive until LIVE_STREAM result callback (detectAsync is asynchronous). */
    @Volatile
    private var inFlightBitmap: Bitmap? = null

    @Volatile
    private var inFlightBitmapFromYuvPool = false

    var onLandmarks: ((DoubleArray) -> Unit)? = null
    var onError: ((String) -> Unit)? = null
    var onPipelineIdle: (() -> Unit)? = null

    val isInferenceInFlight: Boolean
        get() = inFlight

    fun initialize(context: Context, modelPath: String, preferGpu: Boolean = true) {
        if (landmarker != null && loadedModelPath == modelPath) return
        landmarker?.close()
        landmarker = null
        loadedModelPath = modelPath
        Log.i(TAG, "initialize preferGpu=$preferGpu modelPath=$modelPath")
        val buffer = loadModelFile(modelPath)
            ?: throw IllegalStateException("Pose model file missing: $modelPath")
        // CPU-only: MediaPipe GPU SIGSEGV-kills the app on many Android phones.
        @Suppress("UNUSED_PARAMETER")
        val ignoreGpu = preferGpu
        landmarker = buildLandmarker(context, buffer, Delegate.CPU)
            ?: throw IllegalStateException("Pose model failed to load (CPU).")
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
                .setMinPoseDetectionConfidence(0.55f)
                .setMinPosePresenceConfidence(0.55f)
                .setMinTrackingConfidence(0.65f)
                .setResultListener { result, _ ->
                    val ts = submittedTimestampMs
                    // Result listener thread is unspecified; parse on main, recycle bitmap after.
                    mainHandler.post { deliverResult(result, ts) }
                }
                .setErrorListener { e ->
                    inFlight = false
                    recycleInFlightBitmap()
                    onError?.invoke(e.message ?: "PoseLandmarker error")
                    onPipelineIdle?.invoke()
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
        LowLightPreprocessor.resetAdaptiveState()
    }

    fun dispose() {
        running = false
        recycleInFlightBitmap()
        landmarker?.close()
        landmarker = null
        loadedModelPath = null
    }

    private fun recycleInFlightBitmap() {
        val bmp = inFlightBitmap
        inFlightBitmap = null
        val fromPool = inFlightBitmapFromYuvPool
        inFlightBitmapFromYuvPool = false
        if (bmp == null || bmp.isRecycled) return
        if (fromPool) {
            // Reusable inference buffer — do not recycle.
            return
        }
        bmp.recycle()
    }

    fun detect(
        bitmap: Bitmap,
        timestampMs: Long,
        fromYuvConversionPool: Boolean = false,
        skipExtraScale: Boolean = false,
    ) {
        if (!running || landmarker == null) {
            if (!bitmap.isRecycled) bitmap.recycle()
            return
        }
        if (inFlight) {
            emitDroppedFrame(timestampMs)
            if (!bitmap.isRecycled) bitmap.recycle()
            return
        }
        if (timestampMs <= lastTimestampMs) {
            if (!bitmap.isRecycled) bitmap.recycle()
            return
        }
        lastTimestampMs = timestampMs
        submittedTimestampMs = timestampMs
        // Prior LIVE_STREAM frame finished; release its bitmap before submitting the next.
        recycleInFlightBitmap()
        inFlight = true
        val forInference = if (skipExtraScale) {
            bitmap
        } else {
            scaleForInference(bitmap)
        }
        if (!skipExtraScale && forInference !== bitmap && !bitmap.isRecycled) {
            bitmap.recycle()
        }
        LowLightPreprocessor.processInPlace(forInference)
        inFlightBitmap = forInference
        inFlightBitmapFromYuvPool = fromYuvConversionPool
        try {
            val mpImage = BitmapImageBuilder(forInference).build()
            landmarker?.detectAsync(mpImage, timestampMs)
        } catch (e: Exception) {
            inFlight = false
            recycleInFlightBitmap()
            onError?.invoke(e.message ?: "detect failed")
            onPipelineIdle?.invoke()
        }
    }

    fun emitDroppedFrame(timestampMs: Long) {
        if (!running) return
        onLandmarks?.invoke(doubleArrayOf(timestampMs.toDouble()))
    }

    private fun emitEmpty(timestampMs: Long) = emitDroppedFrame(timestampMs)

    private fun deliverResult(result: PoseLandmarkerResult, timestampMs: Long) {
        try {
            inFlight = false
            if (!running) {
                recycleInFlightBitmap()
                return
            }
            val poses = result.landmarks()
            val ts = timestampMs.toDouble().takeIf { it > 0 }
                ?: submittedTimestampMs.toDouble()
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
        } catch (t: Throwable) {
            Log.e(TAG, "deliverResult failed", t)
            onError?.invoke(t.message ?: "Pose result error")
        } finally {
            // Bitmap must outlive detectAsync; release only after result is consumed.
            recycleInFlightBitmap()
            onPipelineIdle?.invoke()
        }
    }

    private fun scaleForInference(bitmap: Bitmap, maxSide: Int = 480): Bitmap {
        val w = bitmap.width
        val h = bitmap.height
        val longSide = maxOf(w, h)
        if (longSide <= maxSide) return bitmap
        val scale = maxSide.toFloat() / longSide.toFloat()
        val nw = (w * scale).toInt().coerceAtLeast(1)
        val nh = (h * scale).toInt().coerceAtLeast(1)
        return Bitmap.createScaledBitmap(bitmap, nw, nh, true)
    }

    private fun duplicateBuffer(source: ByteBuffer): ByteBuffer? {
        return try {
            source.rewind()
            val dup = ByteBuffer.allocateDirect(source.remaining())
            dup.put(source)
            dup.rewind()
            source.rewind()
            dup
        } catch (e: Exception) {
            Log.w(TAG, "duplicateBuffer failed", e)
            null
        }
    }

    companion object {
        private const val TAG = "PoseEngine"
    }
}