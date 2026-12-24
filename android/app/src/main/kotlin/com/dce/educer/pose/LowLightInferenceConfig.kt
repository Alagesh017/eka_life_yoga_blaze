package com.dce.educer.pose

/**
 * Inference-only preprocessing (camera preview unchanged). Default [OFF] for production.
 */
enum class LowLightInferenceMode {
    OFF,
    BRIGHTNESS_CONTRAST,
    GAMMA,
    ADAPTIVE_CONTRAST,
    TILE_LOCAL,
    ADAPTIVE_AUTO,
}

data class LowLightInferenceConfig(
    val mode: LowLightInferenceMode = LowLightInferenceMode.OFF,
    val gamma: Float = 1.12f,
    val brightnessOffset: Float = 0.05f,
    val contrast: Float = 1.10f,
    val darkEnterLuma: Float = 0.28f,
    val darkExitLuma: Float = 0.36f,
    val maxGain: Float = 1.30f,
    val tileGrid: Int = 4,
)

data class LowLightFrameStats(
    val meanLuma: Float,
    val preprocessMs: Long,
    val appliedMode: LowLightInferenceMode,
    val adaptiveActive: Boolean,
)