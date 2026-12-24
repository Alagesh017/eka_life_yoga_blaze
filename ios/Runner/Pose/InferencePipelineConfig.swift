import Foundation

/// Dart [setYuvPipelineMode] maps here on iOS (Android YUV modes are not used).
enum InferencePipelineMode: String {
  case DIRECT_INFERENCE
  case LEGACY_JPEG
}

enum InferencePipelineConfig {
  static var mode: InferencePipelineMode = .DIRECT_INFERENCE
  static var lastUsedMode: InferencePipelineMode = .DIRECT_INFERENCE
  static var lastConversionMs: Int = 0
  static var lastFallbackToLegacy: Bool = false

  static func resetSession() {
    InferenceBufferPool.release()
    LowLightPreprocessor.resetAdaptiveState()
  }
}