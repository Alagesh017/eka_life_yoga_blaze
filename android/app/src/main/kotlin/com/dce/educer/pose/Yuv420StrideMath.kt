package com.dce.educer.pose

/**
 * Plane indexing for CameraX YUV_420_888 (non-contiguous U/V safe).
 */
object Yuv420StrideMath {
    fun yOffset(
        x: Int,
        y: Int,
        width: Int,
        height: Int,
        yRowStride: Int,
        yPixelStride: Int,
    ): Int {
        val cx = x.coerceIn(0, width - 1)
        val cy = y.coerceIn(0, height - 1)
        return cy * yRowStride + cx * yPixelStride
    }

    fun uOffset(
        x: Int,
        y: Int,
        width: Int,
        height: Int,
        uRowStride: Int,
        uPixelStride: Int,
    ): Int {
        val cx = (x / 2).coerceIn(0, width / 2 - 1)
        val cy = (y / 2).coerceIn(0, height / 2 - 1)
        return cy * uRowStride + cx * uPixelStride
    }

    fun vOffset(
        x: Int,
        y: Int,
        width: Int,
        height: Int,
        vRowStride: Int,
        vPixelStride: Int,
    ): Int {
        val cx = (x / 2).coerceIn(0, width / 2 - 1)
        val cy = (y / 2).coerceIn(0, height / 2 - 1)
        return cy * vRowStride + cx * vPixelStride
    }

    fun inferenceSize(
        bufferWidth: Int,
        bufferHeight: Int,
        rotationDegrees: Int,
        maxSide: Int = 480,
    ): Pair<Int, Int> {
        val rot = ((rotationDegrees % 360) + 360) % 360
        val orientedW = if (rot == 90 || rot == 270) bufferHeight else bufferWidth
        val orientedH = if (rot == 90 || rot == 270) bufferWidth else bufferHeight
        val longSide = maxOf(orientedW, orientedH)
        val scale = if (longSide <= maxSide) 1f else maxSide.toFloat() / longSide
        val outW = (orientedW * scale).toInt().coerceAtLeast(1)
        val outH = (orientedH * scale).toInt().coerceAtLeast(1)
        return outW to outH
    }
}