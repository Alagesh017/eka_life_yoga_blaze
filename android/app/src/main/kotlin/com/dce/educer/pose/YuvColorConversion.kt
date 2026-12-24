package com.dce.educer.pose

object YuvColorConversion {
    fun yuvToArgb(y: Int, u: Int, v: Int): Int {
        val yc = y - 16
        val uc = u - 128
        val vc = v - 128
        var r = (298 * yc + 409 * vc + 128) shr 8
        var g = (298 * yc - 100 * uc - 208 * vc + 128) shr 8
        var b = (298 * yc + 516 * uc + 128) shr 8
        r = r.coerceIn(0, 255)
        g = g.coerceIn(0, 255)
        b = b.coerceIn(0, 255)
        return (0xFF shl 24) or (r shl 16) or (g shl 8) or b
    }

    fun sampleYuvBilinear(
        sx: Float,
        sy: Float,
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
    ): Int {
        val x0 = sx.toInt().coerceIn(0, width - 1)
        val y0 = sy.toInt().coerceIn(0, height - 1)
        val x1 = (x0 + 1).coerceAtMost(width - 1)
        val y1 = (y0 + 1).coerceAtMost(height - 1)
        val tx = sx - x0
        val ty = sy - y0
        val c00 = sampleYuvPoint(
            x0, y0, width, height,
            yBytes, uBytes, vBytes,
            yRowStride, uRowStride, vRowStride,
            yPixelStride, uPixelStride, vPixelStride,
        )
        val c10 = sampleYuvPoint(
            x1, y0, width, height,
            yBytes, uBytes, vBytes,
            yRowStride, uRowStride, vRowStride,
            yPixelStride, uPixelStride, vPixelStride,
        )
        val c01 = sampleYuvPoint(
            x0, y1, width, height,
            yBytes, uBytes, vBytes,
            yRowStride, uRowStride, vRowStride,
            yPixelStride, uPixelStride, vPixelStride,
        )
        val c11 = sampleYuvPoint(
            x1, y1, width, height,
            yBytes, uBytes, vBytes,
            yRowStride, uRowStride, vRowStride,
            yPixelStride, uPixelStride, vPixelStride,
        )
        return lerpArgb(c00, c10, c01, c11, tx, ty)
    }

    private fun sampleYuvPoint(
        x: Int,
        y: Int,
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
    ): Int {
        val yi = Yuv420StrideMath.yOffset(x, y, width, height, yRowStride, yPixelStride)
        val ui = Yuv420StrideMath.uOffset(x, y, width, height, uRowStride, uPixelStride)
        val vi = Yuv420StrideMath.vOffset(x, y, width, height, vRowStride, vPixelStride)
        val yv = yBytes.getOrElse(yi) { 0.toByte() }
        val uv = uBytes.getOrElse(ui) { 128.toByte() }
        val vv = vBytes.getOrElse(vi) { 128.toByte() }
        return yuvToArgb(yv.toInt() and 0xFF, uv.toInt() and 0xFF, vv.toInt() and 0xFF)
    }

    private fun lerpArgb(
        c00: Int,
        c10: Int,
        c01: Int,
        c11: Int,
        tx: Float,
        ty: Float,
    ): Int {
        fun ch(c: Int, shift: Int): Int = (c shr shift) and 0xFF
        fun pack(r: Int, g: Int, b: Int) = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
        val r = bilinear(ch(c00, 16), ch(c10, 16), ch(c01, 16), ch(c11, 16), tx, ty)
        val g = bilinear(ch(c00, 8), ch(c10, 8), ch(c01, 8), ch(c11, 8), tx, ty)
        val b = bilinear(ch(c00, 0), ch(c10, 0), ch(c01, 0), ch(c11, 0), tx, ty)
        return pack(r, g, b)
    }

    private fun bilinear(
        v00: Int,
        v10: Int,
        v01: Int,
        v11: Int,
        tx: Float,
        ty: Float,
    ): Int {
        val top = v00 + (v10 - v00) * tx
        val bot = v01 + (v11 - v01) * tx
        return (top + (bot - top) * ty).toInt().coerceIn(0, 255)
    }
}