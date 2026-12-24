import CoreGraphics
import Foundation
import UIKit

enum CameraImageConverter {

  static func makeCgImageFromBgra(
    width: Int,
    height: Int,
    bytes: Data
  ) throws -> CGImage {
    let expected = width * height * 4
    guard bytes.count >= expected else {
      throw NSError(
        domain: "CameraImageConverter",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "BGRA buffer too small"]
      )
    }

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue
      | CGImageAlphaInfo.premultipliedFirst.rawValue

    let retained = Data(bytes.prefix(expected))
    guard let provider = CGDataProvider(data: retained as CFData) else {
      throw NSError(
        domain: "CameraImageConverter",
        code: 2,
        userInfo: [NSLocalizedDescriptionKey: "BGRA provider failed"]
      )
    }

    guard let cgImage = CGImage(
      width: width,
      height: height,
      bitsPerComponent: 8,
      bitsPerPixel: 32,
      bytesPerRow: width * 4,
      space: colorSpace,
      bitmapInfo: bitmapInfo,
      provider: provider,
      decode: nil,
      shouldInterpolate: false,
      intent: .defaultIntent
    ) else {
      throw NSError(
        domain: "CameraImageConverter",
        code: 2,
        userInfo: [NSLocalizedDescriptionKey: "BGRA decode failed"]
      )
    }
    return cgImage
  }

  static func bgraToUIImage(
    width: Int,
    height: Int,
    bytes: Data,
    rotationDegrees: Int
  ) throws -> UIImage {
    let cgImage = try makeCgImageFromBgra(width: width, height: height, bytes: bytes)
    var uiImage = UIImage(cgImage: cgImage)
    if rotationDegrees != 0 {
      uiImage = uiImage.rotated(byDegrees: rotationDegrees) ?? uiImage
    }
    return uiImage
  }

  static func yuv420ToUIImage(
    width: Int,
    height: Int,
    yBytes: Data,
    uBytes: Data,
    vBytes: Data,
    yRowStride: Int,
    uRowStride: Int,
    vRowStride: Int,
    yPixelStride: Int,
    uPixelStride: Int,
    vPixelStride: Int,
    rotationDegrees: Int
  ) throws -> UIImage {
    let nv21 = yuv420ToNv21(
      width: width,
      height: height,
      yBytes: yBytes,
      uBytes: uBytes,
      vBytes: vBytes,
      yRowStride: yRowStride,
      uRowStride: uRowStride,
      vRowStride: vRowStride,
      yPixelStride: yPixelStride,
      uPixelStride: uPixelStride,
      vPixelStride: vPixelStride
    )

    guard let cgImage = nv21ToCgImage(nv21: nv21, width: width, height: height) else {
      throw NSError(
        domain: "CameraImageConverter",
        code: 3,
        userInfo: [NSLocalizedDescriptionKey: "YUV decode failed"]
      )
    }

    var uiImage = UIImage(cgImage: cgImage)
    if rotationDegrees != 0 {
      uiImage = uiImage.rotated(byDegrees: rotationDegrees) ?? uiImage
    }
    return uiImage
  }

  private static func yuv420ToNv21(
    width: Int,
    height: Int,
    yBytes: Data,
    uBytes: Data,
    vBytes: Data,
    yRowStride: Int,
    uRowStride: Int,
    vRowStride: Int,
    yPixelStride: Int,
    uPixelStride: Int,
    vPixelStride: Int
  ) -> Data {
    var nv21 = Data(count: width * height + width * height / 2)
    nv21.withUnsafeMutableBytes { dstRaw in
      guard let nv21Base = dstRaw.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return }

      yBytes.withUnsafeBytes { yRaw in
        guard let yBase = yRaw.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return }
        var yIndex = 0
        for row in 0..<height {
          var col = 0
          while col < width {
            nv21Base[yIndex] = yBase[row * yRowStride + col * yPixelStride]
            yIndex += 1
            col += 1
          }
        }
      }

      let chromaHeight = height / 2
      let chromaWidth = width / 2
      var uvIndex = width * height

      uBytes.withUnsafeBytes { uRaw in
        vBytes.withUnsafeBytes { vRaw in
          guard let uBase = uRaw.baseAddress?.assumingMemoryBound(to: UInt8.self),
                let vBase = vRaw.baseAddress?.assumingMemoryBound(to: UInt8.self)
          else { return }

          for row in 0..<chromaHeight {
            var col = 0
            while col < chromaWidth {
              let u = uBase[row * uRowStride + col * uPixelStride]
              let v = vBase[row * vRowStride + col * vPixelStride]
              nv21Base[uvIndex] = v
              uvIndex += 1
              nv21Base[uvIndex] = u
              uvIndex += 1
              col += 1
            }
          }
        }
      }
    }
    return nv21
  }

  private static func nv21ToCgImage(nv21: Data, width: Int, height: Int) -> CGImage? {
    let frameSize = width * height
    guard nv21.count >= frameSize + frameSize / 2 else { return nil }

    var rgba = Data(count: frameSize * 4)
    let converted: Bool = nv21.withUnsafeBytes { srcRaw in
      rgba.withUnsafeMutableBytes { dstRaw in
        guard let src = srcRaw.baseAddress?.assumingMemoryBound(to: UInt8.self),
              let dst = dstRaw.baseAddress?.assumingMemoryBound(to: UInt8.self)
        else { return false }

        var yIndex = 0
        for j in 0..<height {
          for i in 0..<width {
            let y = Int(src[yIndex])
            let uvIndex = frameSize + (j / 2) * width + (i / 2) * 2
            let v = Int(src[uvIndex])
            let u = Int(src[uvIndex + 1])

            let c = y - 16
            let d = u - 128
            let e = v - 128

            let r = (298 * c + 409 * e + 128) >> 8
            let g = (298 * c - 100 * d - 208 * e + 128) >> 8
            let b = (298 * c + 516 * d + 128) >> 8

            let out = (j * width + i) * 4
            dst[out] = UInt8(clamping: r)
            dst[out + 1] = UInt8(clamping: g)
            dst[out + 2] = UInt8(clamping: b)
            dst[out + 3] = 255
            yIndex += 1
          }
        }
        return true
      }
    }

    guard converted else { return nil }

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue
      | CGImageAlphaInfo.premultipliedLast.rawValue
    guard let provider = CGDataProvider(data: rgba as CFData) else { return nil }
    return CGImage(
      width: width,
      height: height,
      bitsPerComponent: 8,
      bitsPerPixel: 32,
      bytesPerRow: width * 4,
      space: colorSpace,
      bitmapInfo: bitmapInfo,
      provider: provider,
      decode: nil,
      shouldInterpolate: false,
      intent: .defaultIntent
    )
  }
}

private extension UInt8 {
  init(clamping value: Int) {
    if value < 0 {
      self = 0
    } else if value > 255 {
      self = 255
    } else {
      self = UInt8(value)
    }
  }
}

private extension UIImage {
  func rotated(byDegrees degrees: Int) -> UIImage? {
    guard degrees % 360 != 0 else { return self }
    let radians = CGFloat(degrees) * .pi / 180
    let rotatedSize = CGRect(
      origin: .zero,
      size: size
    ).applying(CGAffineTransform(rotationAngle: radians)).integral.size

    UIGraphicsBeginImageContextWithOptions(rotatedSize, false, scale)
    defer { UIGraphicsEndImageContext() }
    guard let context = UIGraphicsGetCurrentContext() else { return nil }

    context.translateBy(x: rotatedSize.width / 2, y: rotatedSize.height / 2)
    context.rotate(by: radians)
    draw(
      in: CGRect(
        x: -size.width / 2,
        y: -size.height / 2,
        width: size.width,
        height: size.height
      )
    )
    return UIGraphicsGetImageFromCurrentImageContext()
  }
}