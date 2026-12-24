import CoreGraphics
import Foundation
import UIKit

/// BGRA camera frames → rotated, scaled (≤480 long side) inference bitmap in a pooled buffer.
enum BgraInferencePipeline {
  static let maxInferenceSide = 480

  struct PreparedImage {
    let uiImage: UIImage
    let fromPool: Bool
    let skipExtraScale: Bool
  }

  static func prepareFromBgra(
    width: Int,
    height: Int,
    bytes: Data,
    rotationDegrees: Int
  ) throws -> PreparedImage {
    let start = DispatchTime.now().uptimeNanoseconds
    defer {
      InferencePipelineConfig.lastConversionMs = Int(
        (DispatchTime.now().uptimeNanoseconds - start) / 1_000_000
      )
    }

    if InferencePipelineConfig.mode == .LEGACY_JPEG {
      let legacy = try CameraImageConverter.bgraToUIImage(
        width: width,
        height: height,
        bytes: bytes,
        rotationDegrees: rotationDegrees
      )
      InferencePipelineConfig.lastUsedMode = .LEGACY_JPEG
      return PreparedImage(uiImage: legacy, fromPool: false, skipExtraScale: false)
    }

    InferencePipelineConfig.lastUsedMode = .DIRECT_INFERENCE
    InferencePipelineConfig.lastFallbackToLegacy = false

    let srcImage = try CameraImageConverter.makeCgImageFromBgra(
      width: width,
      height: height,
      bytes: bytes
    )

    let rot = ((rotationDegrees % 360) + 360) % 360
    let orientedW = (rot == 90 || rot == 270) ? height : width
    let orientedH = (rot == 90 || rot == 270) ? width : height
    let longSide = max(orientedW, orientedH)
    let scale: CGFloat = longSide > maxInferenceSide
      ? CGFloat(maxInferenceSide) / CGFloat(longSide)
      : 1.0
    let dstW = max(1, Int((CGFloat(orientedW) * scale).rounded()))
    let dstH = max(1, Int((CGFloat(orientedH) * scale).rounded()))

    let context = InferenceBufferPool.obtainContext(width: dstW, height: dstH)
    context.setFillColor(UIColor.black.cgColor)
    context.fill(CGRect(x: 0, y: 0, width: dstW, height: dstH))

    context.saveGState()
    context.translateBy(x: CGFloat(dstW) / 2, y: CGFloat(dstH) / 2)
    if rot != 0 {
      context.rotate(by: CGFloat(rot) * .pi / 180)
    }
    context.scaleBy(x: scale, y: scale)
    context.draw(
      srcImage,
      in: CGRect(
        x: -CGFloat(width) / 2,
        y: -CGFloat(height) / 2,
        width: CGFloat(width),
        height: CGFloat(height)
      )
    )
    context.restoreGState()

    _ = LowLightPreprocessor.processInPlace(context: context)

    guard let outCg = context.makeImage() else {
      throw NSError(
        domain: "BgraInferencePipeline",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "Inference context makeImage failed"]
      )
    }
    let uiImage = UIImage(cgImage: outCg)
    return PreparedImage(uiImage: uiImage, fromPool: true, skipExtraScale: true)
  }
}