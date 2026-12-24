import Foundation
import MediaPipeTasksVision
import UIKit

final class PoseEngine: NSObject {
  private var landmarker: PoseLandmarker?
  private var loadedModelPath: String?

  private let stateLock = NSLock()

  private var running = false
  private var inFlight = false
  private var lastTimestampMs: Int64 = -1
  private var submittedTimestampMs: Int64 = -1

  private var inFlightImage: UIImage?
  private var inFlightFromPool = false

  var onLandmarks: (([Double]) -> Void)?
  var onError: ((String) -> Void)?
  var onPipelineIdle: (() -> Void)?

  var isRunning: Bool {
    stateLock.lock()
    defer { stateLock.unlock() }
    return running
  }

  var isInferenceInFlight: Bool {
    stateLock.lock()
    defer { stateLock.unlock() }
    return inFlight
  }

  func initialize(modelPath: String, preferGpu: Bool) throws {
    if landmarker != nil && loadedModelPath == modelPath { return }

    landmarker = nil
    loadedModelPath = modelPath

    NSLog("[PoseEngine] initialize preferGpu=\(preferGpu) modelPath=\(modelPath)")

    guard let modelData = loadModelFile(path: modelPath) else {
      throw NSError(
        domain: "PoseEngine",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "Pose model file missing: \(modelPath)"]
      )
    }

    // Match Android: MediaPipe runs on CPU for stability across devices.
    _ = preferGpu
    landmarker = try buildLandmarker(modelData: modelData, delegate: .cpu)

    if landmarker == nil {
      throw NSError(
        domain: "PoseEngine",
        code: 2,
        userInfo: [NSLocalizedDescriptionKey: "Pose model failed to load (CPU)."]
      )
    }
  }

  private func loadModelFile(path: String) -> Data? {
    let url = URL(fileURLWithPath: path)
    let exists = FileManager.default.fileExists(atPath: path)
    let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? -1
    NSLog(
      "[PoseEngine] loadModelFile exists=\(exists) length=\(size) absolutePath=\(url.path)"
    )
    do {
      let data = try Data(contentsOf: url)
      NSLog("[PoseEngine] loadModelFile read \(data.count) bytes")
      return data
    } catch {
      NSLog("[PoseEngine] loadModelFile failed for \(path): \(error.localizedDescription)")
      return nil
    }
  }

  private func buildLandmarker(modelData: Data, delegate: Delegate) throws -> PoseLandmarker {
    let baseOptions = BaseOptions(
      modelAssetPath: "",
      modelAssetBuffer: modelData,
      delegate: delegate
    )
    let options = PoseLandmarkerOptions()
    options.baseOptions = baseOptions
    options.runningMode = .liveStream
    options.numPoses = 1
    options.minPoseDetectionConfidence = 0.55
    options.minPosePresenceConfidence = 0.55
    options.minTrackingConfidence = 0.65
    options.poseLandmarkerLiveStreamDelegate = self

    do {
      let marker = try PoseLandmarker(options: options)
      NSLog("[PoseEngine] Pose landmarker ready (\(delegate))")
      return marker
    } catch {
      NSLog("[PoseEngine] PoseLandmarker init failed delegate=\(delegate): \(error.localizedDescription)")
      throw error
    }
  }

  func start() {
    stateLock.lock()
    running = true
    inFlight = false
    stateLock.unlock()
  }

  func stop() {
    stateLock.lock()
    running = false
    inFlight = false
    stateLock.unlock()
    LowLightPreprocessor.resetAdaptiveState()
  }

  func dispose() {
    stateLock.lock()
    running = false
    inFlight = false
    stateLock.unlock()
    clearInFlightImage()
    landmarker = nil
    loadedModelPath = nil
  }

  func emitDroppedFrame(timestampMs: Int64) {
    stateLock.lock()
    let active = running
    stateLock.unlock()
    guard active else { return }
    onLandmarks?([Double(timestampMs)])
  }

  func detect(
    image: UIImage,
    timestampMs: Int64,
    fromInferencePool: Bool = false,
    skipExtraScale: Bool = false
  ) {
    stateLock.lock()
    let canRun = running && landmarker != nil
    if canRun && inFlight {
      stateLock.unlock()
      emitDroppedFrame(timestampMs: timestampMs)
      return
    }
    if canRun && timestampMs <= lastTimestampMs {
      stateLock.unlock()
      emitDroppedFrame(timestampMs: timestampMs)
      return
    }
    if canRun {
      lastTimestampMs = timestampMs
      submittedTimestampMs = timestampMs
      clearInFlightImageLocked()
      inFlight = true
    }
    let marker = landmarker
    stateLock.unlock()

    guard canRun, let marker else { return }

    var forInference: UIImage
    if skipExtraScale {
      forInference = image
    } else {
      forInference = scaleForInference(image) ?? image
    }
    if !fromInferencePool {
      forInference = LowLightPreprocessor.renderAndProcess(image: forInference) ?? forInference
    }

    stateLock.lock()
    inFlightImage = forInference
    inFlightFromPool = fromInferencePool
    stateLock.unlock()

    do {
      let mpImage = try MPImage(uiImage: forInference)
      try marker.detectAsync(image: mpImage, timestampInMilliseconds: Int(timestampMs))
    } catch {
      stateLock.lock()
      inFlight = false
      stateLock.unlock()
      clearInFlightImage()
      onError?(error.localizedDescription)
      onPipelineIdle?()
    }
  }

  private func scaleForInference(_ image: UIImage, maxSide: Int = 480) -> UIImage? {
    let w = image.size.width
    let h = image.size.height
    let longSide = max(w, h)
    if longSide <= CGFloat(maxSide) { return image }
    let scale = CGFloat(maxSide) / longSide
    let nw = max(1, Int((w * scale).rounded()))
    let nh = max(1, Int((h * scale).rounded()))
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: nw, height: nh), format: format)
    return renderer.image { _ in
      image.draw(in: CGRect(x: 0, y: 0, width: nw, height: nh))
    }
  }

  private func clearInFlightImage() {
    stateLock.lock()
    clearInFlightImageLocked()
    stateLock.unlock()
  }

  private func clearInFlightImageLocked() {
    inFlightImage = nil
    inFlightFromPool = false
  }

  private func handleResult(_ result: PoseLandmarkerResult, timestampMs: Int) {
    defer {
      clearInFlightImage()
      onPipelineIdle?()
    }

    stateLock.lock()
    let shouldEmit = running
    inFlight = false
    let ts = Double(timestampMs > 0 ? timestampMs : Int(submittedTimestampMs))
    stateLock.unlock()

    guard shouldEmit else { return }

    let poses = result.landmarks
    if poses.isEmpty || poses[0].isEmpty {
      onLandmarks?([ts])
      return
    }

    let pose = poses[0]
    var out: [Double] = []
    out.reserveCapacity(1 + pose.count * 5)
    out.append(ts)
    for lm in pose {
      out.append(Double(lm.x))
      out.append(Double(lm.y))
      out.append(Double(lm.z))
      out.append(Double(lm.visibility?.doubleValue ?? 0))
      out.append(Double(lm.presence?.doubleValue ?? 0))
    }
    onLandmarks?(out)
  }
}

extension PoseEngine: PoseLandmarkerLiveStreamDelegate {
  func poseLandmarker(
    _ poseLandmarker: PoseLandmarker,
    didFinishDetection result: PoseLandmarkerResult?,
    timestampInMilliseconds: Int,
    error: Error?
  ) {
    if let error = error {
      stateLock.lock()
      inFlight = false
      stateLock.unlock()
      clearInFlightImage()
      onError?(error.localizedDescription)
      onPipelineIdle?()
      return
    }
    guard let result else {
      stateLock.lock()
      inFlight = false
      stateLock.unlock()
      clearInFlightImage()
      onPipelineIdle?()
      return
    }
    handleResult(result, timestampInMilliseconds: timestampInMilliseconds)
  }
}