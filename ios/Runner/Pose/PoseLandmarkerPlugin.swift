import AVFoundation
import Flutter
import UIKit

final class PoseLandmarkerPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private let engine = PoseEngine()
  private let worker = DispatchQueue(label: "com.dce.educer.pose.worker", qos: .userInitiated)

  private var sink: FlutterEventSink?
  private var activeSessions = 0
  private let sessionLock = NSLock()

  private let frameLock = NSLock()
  private var pendingFrameArgs: [String: Any]?
  private var frameDrainScheduled = false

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
    instance.engine.onPipelineIdle = {
      instance.scheduleFrameDrain()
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
      sessionLock.lock()
      if activeSessions == 0 {
        engine.start()
      }
      activeSessions += 1
      sessionLock.unlock()
      result(nil)
    case "stop":
      sessionLock.lock()
      activeSessions = max(0, activeSessions - 1)
      let stopEngine = activeSessions == 0
      sessionLock.unlock()
      if stopEngine {
        engine.stop()
        InferencePipelineConfig.resetSession()
        clearPendingFrames()
      }
      result(nil)
    case "dispose":
      sessionLock.lock()
      activeSessions = max(0, activeSessions - 1)
      let disposeEngine = activeSessions == 0
      sessionLock.unlock()
      if disposeEngine {
        engine.stop()
        engine.dispose()
        InferencePipelineConfig.resetSession()
        clearPendingFrames()
      }
      result(nil)
    case "processCameraFrame":
      guard let args = call.arguments as? [String: Any] else {
        result(nil)
        return
      }
      enqueueFrame(args)
      scheduleFrameDrain()
      result(nil)
    case "setLowLightInferenceConfig":
      if let map = call.arguments as? [String: Any] {
        LowLightPreprocessor.updateConfig(parseLowLightConfig(map))
      }
      result(nil)
    case "resetLowLightAdaptiveState":
      LowLightPreprocessor.resetAdaptiveState()
      result(nil)
    case "getLowLightFrameStats":
      let s = LowLightPreprocessor.lastStats
      result([
        "meanLuma": Double(s.meanLuma),
        "preprocessMs": s.preprocessMs,
        "appliedMode": s.appliedMode.rawValue,
        "adaptiveActive": s.adaptiveActive,
      ])
    case "setYuvPipelineMode":
      if let mode = (call.arguments as? [String: Any])?["mode"] as? String {
        InferencePipelineConfig.mode = mode == "DIRECT_INFERENCE"
          ? .DIRECT_INFERENCE
          : .LEGACY_JPEG
      }
      result(nil)
    case "resetYuvConversionBuffers":
      InferencePipelineConfig.resetSession()
      result(nil)
    case "getYuvPipelineStats":
      result([
        "configuredMode": InferencePipelineConfig.mode.rawValue,
        "lastUsedMode": InferencePipelineConfig.lastUsedMode.rawValue,
        "lastConversionMs": InferencePipelineConfig.lastConversionMs,
        "lastFallbackToLegacy": InferencePipelineConfig.lastFallbackToLegacy,
      ])
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func enqueueFrame(_ args: [String: Any]) {
    frameLock.lock()
    pendingFrameArgs = args
    frameLock.unlock()
  }

  private func clearPendingFrames() {
    frameLock.lock()
    pendingFrameArgs = nil
    frameLock.unlock()
  }

  private func takePendingFrame() -> [String: Any]? {
    frameLock.lock()
    defer { frameLock.unlock() }
    let args = pendingFrameArgs
    pendingFrameArgs = nil
    return args
  }

  fileprivate func scheduleFrameDrain() {
    frameLock.lock()
    if frameDrainScheduled {
      frameLock.unlock()
      return
    }
    frameDrainScheduled = true
    frameLock.unlock()

    worker.async {
      defer {
        self.frameLock.lock()
        self.frameDrainScheduled = false
        self.frameLock.unlock()
      }
      while true {
        if self.engine.isInferenceInFlight {
          return
        }
        guard let args = self.takePendingFrame() else { return }
        self.processFrameOnWorker(args)
      }
    }
  }

  private func processFrameOnWorker(_ args: [String: Any]) {
    if engine.isInferenceInFlight {
      enqueueFrame(args)
      return
    }

    let format = args["format"] as? String ?? ""
    let width = (args["width"] as? NSNumber)?.intValue ?? 0
    let height = (args["height"] as? NSNumber)?.intValue ?? 0
    let rotation = (args["rotation"] as? NSNumber)?.intValue ?? 0
    let timestampMs = (args["timestampMs"] as? NSNumber)?.int64Value
      ?? Int64(Date().timeIntervalSince1970 * 1000)

    do {
      switch format {
      case "bgra":
        guard let bgra = Self.dataFromPlatform(args["bgra"]) else {
          engine.emitDroppedFrame(timestampMs: timestampMs)
          return
        }
        let prepared = try BgraInferencePipeline.prepareFromBgra(
          width: width,
          height: height,
          bytes: bgra,
          rotationDegrees: rotation
        )
        engine.detect(
          image: prepared.uiImage,
          timestampMs: timestampMs,
          fromInferencePool: prepared.fromPool,
          skipExtraScale: prepared.skipExtraScale
        )
      case "yuv420":
        guard let y = Self.dataFromPlatform(args["y"]),
              let u = Self.dataFromPlatform(args["u"]),
              let v = Self.dataFromPlatform(args["v"])
        else {
          engine.emitDroppedFrame(timestampMs: timestampMs)
          return
        }
        let image = try CameraImageConverter.yuv420ToUIImage(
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
        engine.detect(image: image, timestampMs: timestampMs)
      default:
        return
      }
    } catch {
      NSLog("[PoseLandmarker] frame: \(error.localizedDescription)")
      engine.emitDroppedFrame(timestampMs: timestampMs)
    }
  }

  private func parseLowLightConfig(_ map: [String: Any]) -> LowLightInferenceConfig {
    let modeRaw = map["mode"] as? String ?? "OFF"
    let mode = LowLightInferenceMode(rawValue: modeRaw) ?? .OFF
    return LowLightInferenceConfig(
      mode: mode,
      gamma: (map["gamma"] as? NSNumber)?.floatValue ?? 1.12,
      brightnessOffset: (map["brightnessOffset"] as? NSNumber)?.floatValue ?? 0.05,
      contrast: (map["contrast"] as? NSNumber)?.floatValue ?? 1.10,
      darkEnterLuma: (map["darkEnterLuma"] as? NSNumber)?.floatValue ?? 0.28,
      darkExitLuma: (map["darkExitLuma"] as? NSNumber)?.floatValue ?? 0.36,
      maxGain: (map["maxGain"] as? NSNumber)?.floatValue ?? 1.30,
      tileGrid: (map["tileGrid"] as? NSNumber)?.intValue ?? 4
    )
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