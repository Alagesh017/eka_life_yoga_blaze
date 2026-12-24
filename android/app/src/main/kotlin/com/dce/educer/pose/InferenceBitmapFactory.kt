package com.dce.educer.pose

import android.graphics.Bitmap
import android.os.SystemClock

data class InferenceBitmapResult(
    val bitmap: Bitmap,
    /** When true, [PoseEngine] must not scale again (already inference-sized). */
    val skipExtraScale: Boolean,
    val conversionMs: Long,
    val pipelineMode: YuvPipelineMode,
)

object InferenceBitmapFactory {

    fun fromYuv420(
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
    ): InferenceBitmapResult {
        val start = SystemClock.elapsedRealtimeNanos()
        if (YuvPipelineConfig.mode == YuvPipelineMode.DIRECT_INFERENCE) {
            try {
                val bmp = Yuv420DirectConverter.toInferenceBitmap(
                    width, height,
                    yBytes, uBytes, vBytes,
                    yRowStride, uRowStride, vRowStride,
                    yPixelStride, uPixelStride, vPixelStride,
                    rotationDegrees,
                )
                val ms = (SystemClock.elapsedRealtimeNanos() - start) / 1_000_000
                YuvPipelineConfig.lastConversionMs = ms
                YuvPipelineConfig.lastUsedMode = YuvPipelineMode.DIRECT_INFERENCE
                YuvPipelineConfig.lastFallbackToLegacy = false
                return InferenceBitmapResult(
                    bitmap = bmp,
                    skipExtraScale = true,
                    conversionMs = ms,
                    pipelineMode = YuvPipelineMode.DIRECT_INFERENCE,
                )
            } catch (t: Throwable) {
                android.util.Log.w(
                    "InferenceBitmapFactory",
                    "direct YUV failed; falling back to legacy JPEG path",
                    t,
                )
                YuvPipelineConfig.lastFallbackToLegacy = true
            }
        }
        val legacy = CameraImageConverter.yuv420ToBitmap(
            width, height,
            yBytes, uBytes, vBytes,
            yRowStride, uRowStride, vRowStride,
            yPixelStride, uPixelStride, vPixelStride,
            rotationDegrees,
        )
        val ms = (SystemClock.elapsedRealtimeNanos() - start) / 1_000_000
        YuvPipelineConfig.lastConversionMs = ms
        YuvPipelineConfig.lastUsedMode = YuvPipelineMode.LEGACY_JPEG
        return InferenceBitmapResult(
            bitmap = legacy,
            skipExtraScale = false,
            conversionMs = ms,
            pipelineMode = YuvPipelineMode.LEGACY_JPEG,
        )
    }
}