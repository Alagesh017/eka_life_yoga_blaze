package com.dce.educer

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.graphics.Rect
import android.graphics.YuvImage
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarkerResult
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer

/**
 * MediaPipe BlazePose using a `.task` model file on disk (lite / full from Flutter assets).
 */
object BlazePoseLandmarkerHolder {
    private const val TAG = "BlazePoseLandmarker"

    private var landmarker: PoseLandmarker? = null

    fun initialize(modelPath: String, useGpu: Boolean): Boolean {
        Log.i(TAG, "initialize modelPath=$modelPath useGpu=$useGpu")
        dispose()
        val buffer = loadModelFile(modelPath) ?: return false
        return if (useGpu) {
            tryCreate(buffer, Delegate.GPU) || tryCreate(buffer, Delegate.CPU)
        } else {
            tryCreate(buffer, Delegate.CPU)
        }
    }

    private fun loadModelFile(path: String): ByteBuffer? {
        val file = java.io.File(path)
        Log.i(
            TAG,
            "loadModelFile exists=${file.exists()} canRead=${file.canRead()} " +
                "length=${if (file.isFile) file.length() else -1L} path=$path",
        )
        return try {
            val bytes = file.readBytes()
            Log.i(TAG, "loadModelFile read ${bytes.size} bytes")
            val buffer = ByteBuffer.allocateDirect(bytes.size)
            buffer.put(bytes)
            buffer.rewind()
            buffer
        } catch (e: Exception) {
            Log.e(TAG, "loadModelFile failed", e)
            null
        }
    }

    private fun tryCreate(modelBuffer: ByteBuffer, delegate: Delegate): Boolean {
        return try {
            modelBuffer.rewind()
            val baseOptions = BaseOptions.builder()
                .setModelAssetBuffer(modelBuffer)
                .setDelegate(delegate)
                .build()
            val options = PoseLandmarker.PoseLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setRunningMode(RunningMode.IMAGE)
                .setNumPoses(1)
                .setMinPoseDetectionConfidence(0.5f)
                .setMinPosePresenceConfidence(0.5f)
                .setMinTrackingConfidence(0.5f)
                .build()
            landmarker = PoseLandmarker.createFromOptions(
                AppContextHolder.appContext,
                options,
            )
            Log.i(TAG, "PoseLandmarker ready delegate=$delegate")
            true
        } catch (e: Exception) {
            Log.e(TAG, "init failed delegate=$delegate", e)
            landmarker?.close()
            landmarker = null
            false
        }
    }

    fun processFrame(
        planes: List<Map<String, Any>>,
        width: Int,
        height: Int,
        format: String,
        rotation: Int,
    ): Map<String, Any?> {
        val mp = landmarker
            ?: return mapOf("poses" to emptyList<Any>(), "imageWidth" to width, "imageHeight" to height)
        val bitmap = when (format) {
            "yuv420", "nv21" -> yuvToBitmap(planes, width, height)
            "bgra8888" -> bgraToBitmap(planes, width, height)
            else -> return mapOf("poses" to emptyList<Any>(), "imageWidth" to width, "imageHeight" to height)
        } ?: return mapOf("poses" to emptyList<Any>(), "imageWidth" to width, "imageHeight" to height)

        val input = if (rotation != 0) rotateBitmap(bitmap, rotation) else bitmap
        val mpImage = BitmapImageBuilder(input).build()
        val result: PoseLandmarkerResult = mp.detect(mpImage)
        if (input != bitmap) input.recycle()
        bitmap.recycle()

        val poses = result.landmarks().map { list ->
            list.mapIndexed { index, lm ->
                mapOf(
                    "index" to index,
                    "x" to lm.x().toDouble(),
                    "y" to lm.y().toDouble(),
                    "z" to lm.z().toDouble(),
                    "visibility" to (lm.visibility().orElse(0f).toDouble()),
                )
            }
        }

        return mapOf(
            "poses" to poses,
            "imageWidth" to width,
            "imageHeight" to height,
        )
    }

    fun dispose() {
        landmarker?.close()
        landmarker = null
    }

    private fun yuvToBitmap(planes: List<Map<String, Any>>, width: Int, height: Int): Bitmap? {
        val yPlane = planes[0]["bytes"] as? ByteArray ?: return null
        val uPlane = if (planes.size > 1) planes[1]["bytes"] as? ByteArray else null
        val vPlane = if (planes.size > 2) planes[2]["bytes"] as? ByteArray else null

        val nv21: ByteArray = if (uPlane != null && vPlane != null) {
            val out = ByteArray(width * height * 3 / 2)
            System.arraycopy(yPlane, 0, out, 0, yPlane.size.coerceAtMost(width * height))
            val uvSize = width * height / 4
            var offset = width * height
            for (i in 0 until uvSize) {
                if (i < vPlane.size && i < uPlane.size) {
                    out[offset++] = vPlane[i]
                    out[offset++] = uPlane[i]
                }
            }
            out
        } else {
            yPlane
        }

        val yuvImage = YuvImage(nv21, android.graphics.ImageFormat.NV21, width, height, null)
        val out = ByteArrayOutputStream()
        yuvImage.compressToJpeg(Rect(0, 0, width, height), 90, out)
        return BitmapFactory.decodeByteArray(out.toByteArray(), 0, out.size())
    }

    private fun bgraToBitmap(planes: List<Map<String, Any>>, width: Int, height: Int): Bitmap? {
        val bytes = planes[0]["bytes"] as? ByteArray ?: return null
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        bitmap.copyPixelsFromBuffer(ByteBuffer.wrap(bytes))
        return bitmap
    }

    private fun rotateBitmap(bitmap: Bitmap, rotation: Int): Bitmap {
        val matrix = Matrix()
        matrix.postRotate(rotation.toFloat())
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }
}

/** Application context for MediaPipe (set from MainActivity). */
object AppContextHolder {
    lateinit var appContext: android.content.Context
}