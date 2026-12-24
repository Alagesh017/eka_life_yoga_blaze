import CoreGraphics
import Foundation

/// Operates on the inference bitmap in-place (after scale). Preview is not touched.
enum LowLightPreprocessor {
  private static var config = LowLightInferenceConfig()
  private static let adaptiveGate = LowLightAdaptiveGate()

  private(set) static var lastStats = LowLightFrameStats(
    meanLuma: 0,
    preprocessMs: 0,
    appliedMode: .OFF,
    adaptiveActive: false
  )

  static func updateConfig(_ next: LowLightInferenceConfig) {
    config = next
    adaptiveGate.reset(enter: next.darkEnterLuma, exit: next.darkExitLuma)
  }

  static func resetAdaptiveState() {
    adaptiveGate.reset(
      enter: config.darkEnterLuma,
      exit: config.darkExitLuma
    )
  }

  @discardableResult
  static func processInPlace(context: CGContext) -> LowLightFrameStats {
    let start = DispatchTime.now().uptimeNanoseconds
    let mean = estimateMeanLuma(context: context)
    let cfg = config
    let mode = resolveMode(cfg: cfg, meanLuma: mean)
    if mode != .OFF {
      switch mode {
      case .BRIGHTNESS_CONTRAST:
        applyBrightnessContrast(
          context: context,
          brightness: cfg.brightnessOffset,
          contrast: cfg.contrast,
          maxGain: cfg.maxGain
        )
      case .GAMMA:
        applyGamma(context: context, gamma: min(max(cfg.gamma, 0.85), 1.45))
      case .ADAPTIVE_CONTRAST:
        applyAdaptiveContrast(context: context, maxGain: cfg.maxGain)
      case .TILE_LOCAL:
        applyTileLocal(
          context: context,
          grid: min(max(cfg.tileGrid, 2), 8),
          maxGain: cfg.maxGain
        )
      default:
        break
      }
    }
    let ms = Int((DispatchTime.now().uptimeNanoseconds - start) / 1_000_000)
    let stats = LowLightFrameStats(
      meanLuma: mean,
      preprocessMs: ms,
      appliedMode: mode,
      adaptiveActive: mode != .OFF && cfg.mode == .ADAPTIVE_AUTO
    )
    lastStats = stats
    return stats
  }

  private static func resolveMode(
    cfg: LowLightInferenceConfig,
    meanLuma: Float
  ) -> LowLightInferenceMode {
    switch cfg.mode {
    case .OFF:
      return .OFF
    case .ADAPTIVE_AUTO:
      return adaptiveGate.update(meanLuma: meanLuma) ? .BRIGHTNESS_CONTRAST : .OFF
    default:
      return cfg.mode
    }
  }

  static func estimateMeanLuma(context: CGContext) -> Float {
    let w = context.width
    let h = context.height
    guard w > 0, h > 0,
          let data = context.data?.assumingMemoryBound(to: UInt8.self)
    else { return 0 }

    let stepX = max(1, w / 64)
    let stepY = max(1, h / 64)
    let bytesPerRow = w * 4
    var sum = 0.0
    var count = 0
    var y = 0
    while y < h {
      var x = 0
      while x < w {
        let offset = y * bytesPerRow + x * 4
        let b = Int(data[offset])
        let g = Int(data[offset + 1])
        let r = Int(data[offset + 2])
        sum += (0.299 * Double(r) + 0.587 * Double(g) + 0.114 * Double(b)) / 255.0
        count += 1
        x += stepX
      }
      y += stepY
    }
    return count == 0 ? 0 : Float(sum / Double(count))
  }

  private static func applyBrightnessContrast(
    context: CGContext,
    brightness: Float,
    contrast: Float,
    maxGain: Float
  ) {
    let w = context.width
    let h = context.height
    guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return }
    let c = min(max(contrast, 1), maxGain)
    let b = min(max(brightness, -0.15), 0.18)
    let bytesPerRow = w * 4
    for y in 0..<h {
      for x in 0..<w {
        let offset = y * bytesPerRow + x * 4
        let bp = Int(data[offset])
        let gp = Int(data[offset + 1])
        let rp = Int(data[offset + 2])
        data[offset] = adjustChannel(bp, contrast: c, brightness: b)
        data[offset + 1] = adjustChannel(gp, contrast: c, brightness: b)
        data[offset + 2] = adjustChannel(rp, contrast: c, brightness: b)
      }
    }
  }

  private static func applyGamma(context: CGContext, gamma: Float) {
    let invGamma = 1.0 / Double(gamma)
    var table = [UInt8](repeating: 0, count: 256)
    for i in 0..<256 {
      let v = pow(Double(i) / 255.0, invGamma) * 255.0
      table[i] = UInt8(min(255, max(0, Int(v.rounded()))))
    }
    let w = context.width
    let h = context.height
    guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return }
    let bytesPerRow = w * 4
    for y in 0..<h {
      for x in 0..<w {
        let offset = y * bytesPerRow + x * 4
        data[offset] = table[Int(data[offset])]
        data[offset + 1] = table[Int(data[offset + 1])]
        data[offset + 2] = table[Int(data[offset + 2])]
      }
    }
  }

  private static func applyAdaptiveContrast(context: CGContext, maxGain: Float) {
    let mean = estimateMeanLuma(context: context)
    let spread = min(max(0.5 - mean, 0.08), 0.42)
    let contrast = min(1 + spread, maxGain)
    applyBrightnessContrast(
      context: context,
      brightness: spread * 0.08,
      contrast: contrast,
      maxGain: maxGain
    )
  }

  private static func applyTileLocal(context: CGContext, grid: Int, maxGain: Float) {
    let w = context.width
    let h = context.height
    let tileW = max(1, w / grid)
    let tileH = max(1, h / grid)
    for ty in 0..<grid {
      for tx in 0..<grid {
        let x0 = tx * tileW
        let y0 = ty * tileH
        let tw = min(tileW, w - x0)
        let th = min(tileH, h - y0)
        if tw <= 0 || th <= 0 { continue }
        let localMean = estimateRegionMeanLuma(
          context: context,
          x0: x0,
          y0: y0,
          tw: tw,
          th: th
        )
        if localMean >= 0.38 { continue }
        let gain = min(1.08 + (0.38 - localMean) * 0.5, maxGain)
        mutateRegion(context: context, x0: x0, y0: y0, tw: tw, th: th) { r, g, b in
          (
            adjustChannel(Int(r), contrast: gain, brightness: 0.03),
            adjustChannel(Int(g), contrast: gain, brightness: 0.03),
            adjustChannel(Int(b), contrast: gain, brightness: 0.03)
          )
        }
      }
    }
  }

  private static func estimateRegionMeanLuma(
    context: CGContext,
    x0: Int,
    y0: Int,
    tw: Int,
    th: Int
  ) -> Float {
    let stepX = max(1, tw / 8)
    let stepY = max(1, th / 8)
    guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return 0 }
    let bytesPerRow = context.width * 4
    var sum = 0.0
    var count = 0
    var y = y0
    while y < y0 + th {
      var x = 0
      while x < tw {
        let offset = y * bytesPerRow + (x0 + x) * 4
        let b = Int(data[offset])
        let g = Int(data[offset + 1])
        let r = Int(data[offset + 2])
        sum += (0.299 * Double(r) + 0.587 * Double(g) + 0.114 * Double(b)) / 255.0
        count += 1
        x += stepX
      }
      y += stepY
    }
    return count == 0 ? 0 : Float(sum / Double(count))
  }

  private static func mutateRegion(
    context: CGContext,
    x0: Int,
    y0: Int,
    tw: Int,
    th: Int,
    transform: (UInt8, UInt8, UInt8) -> (UInt8, UInt8, UInt8)
  ) {
    guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return }
    let bytesPerRow = context.width * 4
    for y in y0..<(y0 + th) {
      for x in x0..<(x0 + tw) {
        let offset = y * bytesPerRow + x * 4
        let (nr, ng, nb) = transform(data[offset + 2], data[offset + 1], data[offset])
        data[offset] = nb
        data[offset + 1] = ng
        data[offset + 2] = nr
      }
    }
  }

  /// Draws [image] into the pooled buffer, applies active preprocess mode, returns result.
  static func renderAndProcess(image: UIImage) -> UIImage? {
    guard let cg = image.cgImage else { return nil }
    let w = cg.width
    let h = cg.height
    let context = InferenceBufferPool.obtainContext(width: w, height: h)
    context.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    _ = processInPlace(context: context)
    guard let out = context.makeImage() else { return nil }
    return UIImage(cgImage: out)
  }

  private static func adjustChannel(
    _ c: Int,
    contrast: Float,
    brightness: Float
  ) -> UInt8 {
    let v = ((Float(c) / 255.0 - 0.5) * contrast + 0.5 + brightness) * 255.0
    return UInt8(min(255, max(0, Int(v.rounded()))))
  }
}