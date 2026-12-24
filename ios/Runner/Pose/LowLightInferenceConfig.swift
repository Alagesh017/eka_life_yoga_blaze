import Foundation

/// Inference-only preprocessing (preview unchanged). Default OFF for production.
enum LowLightInferenceMode: String {
  case OFF
  case BRIGHTNESS_CONTRAST
  case GAMMA
  case ADAPTIVE_CONTRAST
  case TILE_LOCAL
  case ADAPTIVE_AUTO
}

struct LowLightInferenceConfig {
  var mode: LowLightInferenceMode = .OFF
  var gamma: Float = 1.12
  var brightnessOffset: Float = 0.05
  var contrast: Float = 1.10
  var darkEnterLuma: Float = 0.28
  var darkExitLuma: Float = 0.36
  var maxGain: Float = 1.30
  var tileGrid: Int = 4
}

struct LowLightFrameStats {
  let meanLuma: Float
  let preprocessMs: Int
  let appliedMode: LowLightInferenceMode
  let adaptiveActive: Bool
}