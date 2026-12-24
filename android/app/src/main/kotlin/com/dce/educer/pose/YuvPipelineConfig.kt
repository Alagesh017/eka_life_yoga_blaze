package com.dce.educer.pose

/**
 * Android YUV conversion mode. [LEGACY_JPEG] remains production default until device validation.
 */
enum class YuvPipelineMode {
    LEGACY_JPEG,
    DIRECT_INFERENCE,
}

object YuvPipelineConfig {
    @Volatile
    var mode: YuvPipelineMode = YuvPipelineMode.LEGACY_JPEG

    @Volatile
    var lastConversionMs: Long = 0

    @Volatile
    var lastUsedMode: YuvPipelineMode = YuvPipelineMode.LEGACY_JPEG

    @Volatile
    var lastFallbackToLegacy: Boolean = false

    fun resetSession() {
        YuvConversionBufferPool.release()
    }
}