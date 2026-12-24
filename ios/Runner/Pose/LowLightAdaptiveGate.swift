import Foundation

/// Temporal hysteresis — avoids toggling enhancement on single dark/noisy frames.
final class LowLightAdaptiveGate {
  private var enterLuma: Float = 0.28
  private var exitLuma: Float = 0.36
  private var enhancing = false
  private var smoothedLuma: Float = 0.5
  private let smoothAlpha: Float = 0.18

  func reset(enter: Float = 0.28, exit: Float = 0.36) {
    enterLuma = enter
    exitLuma = exit
    enhancing = false
    smoothedLuma = 0.5
  }

  func update(meanLuma: Float) -> Bool {
    smoothedLuma += (meanLuma - smoothedLuma) * smoothAlpha
    if !enhancing && smoothedLuma < enterLuma { enhancing = true }
    if enhancing && smoothedLuma > exitLuma { enhancing = false }
    return enhancing
  }
}