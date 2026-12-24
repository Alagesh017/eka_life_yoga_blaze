package com.dce.educer.pose

import android.graphics.Bitmap
import android.graphics.Matrix

/**
 * YUV420 planes → inference-sized ARGB bitmap (rotate + scale in one pass).
 */
object Yuv420DirectConverter {

    private const val MAX_INFERENCE_SIDE = 480

    fun toInferenceBitmap(
        width: Int,
        height: Int,
        yBytes: ByteArray,
        uBytes: ByteArray,
        vBytes: ByteArray,
        yRowStride: Int,
        uRowStride: Int,
        vRowStride: Int,
        yPixelStride: Int,
        uPixelStride: Int,
        vPixelStride: Int,
        rotationDegrees: Int,
    ): Bitmap {
        val (outW, outH) = Yuv420StrideMath.inferenceSize(
            width, height, rotationDegrees, MAX_INFERENCE_SIDE,
        )
        val rot = ((rotationDegrees % 360) + 360) % 360
        val orientedW = if (rot == 90 || rot == 270) height else width
        val orientedH = if (rot == 90 || rot == 270) width else height
        val scaleX = outW.toFloat() / orientedW.toFloat()
        val scaleY = outH.toFloat() / orientedH.toFloat()

        val rotateInv = Matrix()
        val rotateFwd = Matrix().apply { postRotate(rotationDegrees.toFloat()) }
        check(rotateFwd.invert(rotateInv)) { "rotation invert failed" }

        val bitmap = YuvConversionBufferPool.obtainInferenceBitmap(outW, outH)
        val row = YuvConversionBufferPool.obtainPixelRow(outW)

        for (oy in 0 until outH) {
            for (ox in 0 until outW) {
                val oFx = (ox + 0.5f) / scaleX - 0.5f
                val oFy = (oy + 0.5f) / scaleY - 0.5f
                val pts = floatArrayOf(oFx, oFy)
                rotateInv.mapPoints(pts)
                row[ox] = YuvColorConversion.sampleYuvBilinear(
                    pts[0],
                    pts[1],
                    width,
                    height,
                    yBytes,
                    uBytes,
                    vBytes,
                    yRowStride,
                    uRowStride,
                    vRowStride,
                    yPixelStride,
                    uPixelStride,
                    vPixelStride,
                )
            }
            bitmap.setPixels(row, 0, outW, 0, oy, outW, 1)
        }
        return bitmap
    }
}