package com.dce.educer.pose

/**
 * Temporal hysteresis — avoids toggling enhancement on single dark/noisy frames.
 */
class LowLightAdaptiveGate {
    private var enterLuma = 0.28f
    private var exitLuma = 0.36f
    private var enhancing = false
    private var smoothedLuma = 0.5f
    private val smoothAlpha = 0.18f

    fun reset(enter: Float = enterLuma, exit: Float = exitLuma) {
        enterLuma = enter
        exitLuma = exit
        enhancing = false
        smoothedLuma = 0.5f
    }

    fun update(meanLuma: Float): Boolean {
        smoothedLuma += (meanLuma - smoothedLuma) * smoothAlpha
        if (!enhancing && smoothedLuma < enterLuma) enhancing = true
        if (enhancing && smoothedLuma > exitLuma) enhancing = false
        return enhancing
    }
}