import AVFoundation
import Flutter
import UIKit

final class PoseLandmarkerPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private let engine = PoseEngine()
  private let worker = DispatchQueue(label: "com.dce.educer.pose.worker", qos: .userInitiated)

  private var sink: FlutterEventSink?

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = PoseLandmarkerPlugin()
    let messenger = registrar.messenger()

    let method = FlutterMethodChannel(
      name: "com.dce.educer/pose",
      binaryMessenger: messenger
    )
    method.setMethodCallHandler(instance.handle)

    let events = FlutterEventChannel(
      name: "com.dce.educer/pose/events",
      binaryMessenger: messenger
    )
    events.setStreamHandler(instance)

    instance.engine.onLandmarks = { data in
      DispatchQueue.main.async {
        guard instance.engine.isRunning, let sink = instance.sink else { return }
        sink(data)
      }
    }
    instance.engine.onError = { message in
      NSLog("[PoseLandmarker] \(message)")
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "requestCameraPermission":
      requestCameraPermission(result: result)
    case "initialize":
      guard let args = call.arguments as? [String: Any],
            let modelPath = args["modelPath"] as? String,
            !modelPath.isEmpty
      else {
        result(FlutterError(code: "INIT_FAILED", message: "modelPath required", details: nil))
        return
      }
      let useGpu = args["useGpu"] as? Bool ?? true
      NSLog("[PoseLandmarker] initialize request modelPath=\(modelPath) useGpu=\(useGpu)")
      worker.async {
        do {
          try self.engine.initialize(modelPath: modelPath, preferGpu: useGpu)
          NSLog("[PoseLandmarker] initialize success")
          DispatchQueue.main.async { result(nil) }
        } catch {
          NSLog("[PoseLandmarker] initialize failed: \(error.localizedDescription)")
          DispatchQueue.main.async {
            result(
              FlutterError(
                code: "INIT_FAILED",
                message: error.localizedDescription,
                details: String(describing: type(of: error))
              )
            )
          }
        }
      }
    case "start":
      engine.start()
      result(nil)
    case "stop":
      engine.stop()
      result(nil)
    case "dispose":
      engine.dispose()
      result(nil)
    case "processCameraFrame":
      guard let args = call.arguments as? [String: Any],
            let format = args["format"] as? String
      else {
        result(nil)
        return
      }
      let width = (args["width"] as? NSNumber)?.intValue ?? 0
      let height = (args["height"] as? NSNumber)?.intValue ?? 0
      let rotation = (args["rotation"] as? NSNumber)?.intValue ?? 0
      let timestampMs = (args["timestampMs"] as? NSNumber)?.int64Value ?? Int64(Date().timeIntervalSince1970 * 1000)

      worker.async {
        do {
          let image: UIImage
          switch format {
          case "bgra":
            guard let bgra = Self.dataFromPlatform(args["bgra"]) else { return }
            image = try CameraImageConverter.bgraToUIImage(
              width: width,
              height: height,
              bytes: bgra,
              rotationDegrees: rotation
            )
          case "yuv420":
            guard let y = Self.dataFromPlatform(args["y"]),
                  let u = Self.dataFromPlatform(args["u"]),
                  let v = Self.dataFromPlatform(args["v"])
            else { return }
            image = try CameraImageConverter.yuv420ToUIImage(
              width: width,
              height: height,
              yBytes: y,
              uBytes: u,
              vBytes: v,
              yRowStride: (args["yRowStride"] as? NSNumber)?.intValue ?? width,
              uRowStride: (args["uRowStride"] as? NSNumber)?.intValue ?? width / 2,
              vRowStride: (args["vRowStride"] as? NSNumber)?.intValue ?? width / 2,
              yPixelStride: (args["yPixelStride"] as? NSNumber)?.intValue ?? 1,
              uPixelStride: (args["uPixelStride"] as? NSNumber)?.intValue ?? 1,
              vPixelStride: (args["vPixelStride"] as? NSNumber)?.intValue ?? 1,
              rotationDegrees: rotation
            )
          default:
            return
          }
          self.engine.detect(image: image, timestampMs: timestampMs)
        } catch {
          NSLog("[PoseLandmarker] frame: \(error.localizedDescription)")
        }
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func requestCameraPermission(result: @escaping FlutterResult) {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      result(true)
    case .notDetermined:
      AVCaptureDevice.requestAccess(for: .video) { granted in
        DispatchQueue.main.async { result(granted) }
      }
    default:
      result(false)
    }
  }

  private static func dataFromPlatform(_ value: Any?) -> Data? {
    switch value {
    case let data as FlutterStandardTypedData:
      return data.data
    case let data as Data:
      return data
    case let array as [UInt8]:
      return Data(array)
    case let array as [Int]:
      return Data(array.map { UInt8(truncatingIfNeeded: $0) })
    default:
      return nil
    }
  }
}