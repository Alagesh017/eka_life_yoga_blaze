import CoreGraphics
import Foundation

/// Worker-thread only (single pose worker queue). Not reused while inference is in flight.
enum InferenceBufferPool {
  private static var context: CGContext?
  private static var width: Int = 0
  private static var height: Int = 0

  static func obtainContext(width dstW: Int, height dstH: Int) -> CGContext {
    if let ctx = context, width == dstW, height == dstH {
      return ctx
    }
    release()
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue
      | CGImageAlphaInfo.premultipliedFirst.rawValue
    guard let ctx = CGContext(
      data: nil,
      width: dstW,
      height: dstH,
      bitsPerComponent: 8,
      bytesPerRow: dstW * 4,
      space: colorSpace,
      bitmapInfo: bitmapInfo
    ) else {
      fatalError("InferenceBufferPool: CGContext create failed")
    }
    ctx.interpolationQuality = .medium
    context = ctx
    width = dstW
    height = dstH
    return ctx
  }

  static func release() {
    context = nil
    width = 0
    height = 0
  }
}