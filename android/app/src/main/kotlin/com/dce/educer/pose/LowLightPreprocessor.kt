package com.dce.educer.pose

import android.graphics.Bitmap
import android.os.SystemClock
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/**
 * Operates on the inference bitmap in-place (after [PoseEngine.scaleForInference]).
 * Preview texture is not touched.
 */
object LowLightPreprocessor {

    @Volatile
    var config: LowLightInferenceConfig = LowLightInferenceConfig()

    private val adaptiveGate = LowLightAdaptiveGate()

    @Volatile
    var lastStats: LowLightFrameStats = LowLightFrameStats(
        meanLuma = 0f,
        preprocessMs = 0,
        appliedMode = LowLightInferenceMode.OFF,
        adaptiveActive = false,
    )
        private set

    fun updateConfig(next: LowLightInferenceConfig) {
        config = next
        adaptiveGate.reset(next.darkEnterLuma, next.darkExitLuma)
    }

    fun resetAdaptiveState() {
        val cfg = config
        adaptiveGate.reset(cfg.darkEnterLuma, cfg.darkExitLuma)
    }

    fun processInPlace(bitmap: Bitmap): LowLightFrameStats {
        val start = SystemClock.elapsedRealtimeNanos()
        val mean = estimateMeanLuma(bitmap)
        val cfg = config
        val mode = resolveMode(cfg, mean)
        if (mode != LowLightInferenceMode.OFF) {
            when (mode) {
                LowLightInferenceMode.BRIGHTNESS_CONTRAST ->
                    applyBrightnessContrast(bitmap, cfg.brightnessOffset, cfg.contrast, cfg.maxGain)
                LowLightInferenceMode.GAMMA ->
                    applyGamma(bitmap, cfg.gamma.coerceIn(0.85f, 1.45f))
                LowLightInferenceMode.ADAPTIVE_CONTRAST ->
                    applyAdaptiveContrast(bitmap, cfg.maxGain)
                LowLightInferenceMode.TILE_LOCAL ->
                    applyTileLocal(bitmap, cfg.tileGrid.coerceIn(2, 8), cfg.maxGain)
                else -> Unit
            }
        }
        val ms = (SystemClock.elapsedRealtimeNanos() - start) / 1_000_000
        val stats = LowLightFrameStats(
            meanLuma = mean,
            preprocessMs = ms,
            appliedMode = mode,
            adaptiveActive = mode != LowLightInferenceMode.OFF &&
                cfg.mode == LowLightInferenceMode.ADAPTIVE_AUTO,
        )
        lastStats = stats
        return stats
    }

    fun estimateMeanLuma(bitmap: Bitmap): Float {
        val w = bitmap.width
        val h = bitmap.height
        if (w <= 0 || h <= 0) return 0f
        val stepX = max(1, w / 64)
        val stepY = max(1, h / 64)
        var sum = 0.0
        var count = 0
        val pixels = IntArray(w)
        var y = 0
        while (y < h) {
            bitmap.getPixels(pixels, 0, w, 0, y, w, 1)
            var x = 0
            while (x < w) {
                val c = pixels[x]
                val r = (c shr 16) and 0xFF
                val g = (c shr 8) and 0xFF
                val b = c and 0xFF
                sum += (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
                count++
                x += stepX
            }
            y += stepY
        }
        return if (count == 0) 0f else (sum / count).toFloat()
    }

    private fun resolveMode(cfg: LowLightInferenceConfig, meanLuma: Float): LowLightInferenceMode {
        return when (cfg.mode) {
            LowLightInferenceMode.OFF -> LowLightInferenceMode.OFF
            LowLightInferenceMode.ADAPTIVE_AUTO -> {
                if (adaptiveGate.update(meanLuma)) {
                    LowLightInferenceMode.BRIGHTNESS_CONTRAST
                } else {
                    LowLightInferenceMode.OFF
                }
            }
            else -> cfg.mode
        }
    }

    private fun applyBrightnessContrast(
        bitmap: Bitmap,
        brightness: Float,
        contrast: Float,
        maxGain: Float,
    ) {
        val w = bitmap.width
        val h = bitmap.height
        val pixels = IntArray(w)
        val c = contrast.coerceIn(1f, maxGain)
        val b = brightness.coerceIn(-0.15f, 0.18f)
        for (y in 0 until h) {
            bitmap.getPixels(pixels, 0, w, 0, y, w, 1)
            for (x in 0 until w) {
                pixels[x] = adjustRgb(pixels[x], c, b)
            }
            bitmap.setPixels(pixels, 0, w, 0, y, w, 1)
        }
    }

    private fun applyGamma(bitmap: Bitmap, gamma: Float) {
        val invGamma = 1.0 / gamma.toDouble()
        val table = IntArray(256) { i ->
            (255.0 * (i / 255.0).pow(invGamma)).toInt().coerceIn(0, 255)
        }
        val w = bitmap.width
        val h = bitmap.height
        val pixels = IntArray(w)
        for (y in 0 until h) {
            bitmap.getPixels(pixels, 0, w, 0, y, w, 1)
            for (x in 0 until w) {
                val p = pixels[x]
                val a = p ushr 24
                val r = table[(p shr 16) and 0xFF]
                val g = table[(p shr 8) and 0xFF]
                val b = table[p and 0xFF]
                pixels[x] = (a shl 24) or (r shl 16) or (g shl 8) or b
            }
            bitmap.setPixels(pixels, 0, w, 0, y, w, 1)
        }
    }

    private fun applyAdaptiveContrast(bitmap: Bitmap, maxGain: Float) {
        val mean = estimateMeanLuma(bitmap)
        val spread = (0.5f - mean).coerceIn(0.08f, 0.42f)
        val contrast = (1f + spread).coerceAtMost(maxGain)
        applyBrightnessContrast(bitmap, brightness = spread * 0.08f, contrast = contrast, maxGain)
    }

    private fun applyTileLocal(bitmap: Bitmap, grid: Int, maxGain: Float) {
        val w = bitmap.width
        val h = bitmap.height
        val tileW = max(1, w / grid)
        val tileH = max(1, h / grid)
        val row = IntArray(w)
        for (ty in 0 until grid) {
            for (tx in 0 until grid) {
                val x0 = tx * tileW
                val y0 = ty * tileH
                val tw = min(tileW, w - x0)
                val th = min(tileH, h - y0)
                if (tw <= 0 || th <= 0) continue
                val localMean = estimateRegionMeanLuma(bitmap, x0, y0, tw, th)
                if (localMean >= 0.38f) continue
                val gain = (1.08f + (0.38f - localMean) * 0.5f).coerceAtMost(maxGain)
                for (y in y0 until y0 + th) {
                    bitmap.getPixels(row, 0, tw, x0, y, tw, 1)
                    for (i in 0 until tw) {
                        row[i] = adjustRgb(row[i], gain, 0.03f)
                    }
                    bitmap.setPixels(row, 0, tw, x0, y, tw, 1)
                }
            }
        }
    }

    private fun estimateRegionMeanLuma(
        bitmap: Bitmap,
        x0: Int,
        y0: Int,
        tw: Int,
        th: Int,
    ): Float {
        val stepX = max(1, tw / 8)
        val stepY = max(1, th / 8)
        var sum = 0.0
        var count = 0
        val row = IntArray(tw)
        var y = y0
        while (y < y0 + th) {
            bitmap.getPixels(row, 0, tw, x0, y, tw, 1)
            var x = 0
            while (x < tw) {
                val c = row[x]
                val r = (c shr 16) and 0xFF
                val g = (c shr 8) and 0xFF
                val b = c and 0xFF
                sum += (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
                count++
                x += stepX
            }
            y += stepY
        }
        return if (count == 0) 0f else (sum / count).toFloat()
    }

    private fun adjustRgb(color: Int, contrast: Float, brightness: Float): Int {
        val a = color ushr 24
        fun ch(c: Int): Int {
            val v = ((c / 255f - 0.5f) * contrast + 0.5f + brightness) * 255f
            return min(255, max(0, v.toInt()))
        }
        val r = ch((color shr 16) and 0xFF)
        val g = ch((color shr 8) and 0xFF)
        val b = ch(color and 0xFF)
        return (a shl 24) or (r shl 16) or (g shl 8) or b
    }
}