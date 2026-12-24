package com.dce.educer.pose

import android.graphics.Bitmap

/**
 * Worker-thread only (single [PoseLandmarkerPlugin] executor). Not shared while inference in flight.
 */
object YuvConversionBufferPool {
    private var inferenceBitmap: Bitmap? = null
    private var inferenceW = 0
    private var inferenceH = 0
    private var pixelRow: IntArray = IntArray(0)

    fun obtainInferenceBitmap(width: Int, height: Int): Bitmap {
        val cur = inferenceBitmap
        if (cur != null && !cur.isRecycled &&
            inferenceW == width && inferenceH == height
        ) {
            return cur
        }
        cur?.takeIf { !it.isRecycled }?.recycle()
        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        inferenceBitmap = bmp
        inferenceW = width
        inferenceH = height
        return bmp
    }

    fun obtainPixelRow(width: Int): IntArray {
        if (pixelRow.size < width) {
            pixelRow = IntArray(width)
        }
        return pixelRow
    }

    fun release() {
        inferenceBitmap?.takeIf { !it.isRecycled }?.recycle()
        inferenceBitmap = null
        inferenceW = 0
        inferenceH = 0
        pixelRow = IntArray(0)
    }
}