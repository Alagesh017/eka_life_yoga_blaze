package com.dce.educer.pose

import org.junit.Assert.assertEquals
import org.junit.Test

class Yuv420StrideMathTest {

    @Test
    fun inferenceSizePortraitNoScale() {
        val (w, h) = Yuv420StrideMath.inferenceSize(1280, 720, 0, 480)
        assertEquals(480, w)
        assertEquals(270, h)
    }

    @Test
    fun inferenceSizeRot90SwapsBeforeScale() {
        val (w, h) = Yuv420StrideMath.inferenceSize(1280, 720, 90, 480)
        assertEquals(270, w)
        assertEquals(480, h)
    }

    @Test
    fun yOffsetRespectsPixelStride() {
        val offset = Yuv420StrideMath.yOffset(2, 1, 8, 8, yRowStride = 16, yPixelStride = 2)
        assertEquals(1 * 16 + 2 * 2, offset)
    }

    @Test
    fun uOffsetUsesChromaSubsampling() {
        val offset = Yuv420StrideMath.uOffset(5, 3, 8, 8, uRowStride = 8, uPixelStride = 1)
        assertEquals((3 / 2) * 8 + (5 / 2), offset)
    }

    @Test
    fun oddDimensionsClampSafely() {
        val (w, h) = Yuv420StrideMath.inferenceSize(1279, 719, 0, 480)
        assert(w >= 1)
        assert(h >= 1)
    }
}