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

  var onLandmarks: (([Double]) -> Void)?
  var onError: ((String) -> Void)?

  var isRunning: Bool {
    stateLock.lock()
    defer { stateLock.unlock() }
    return running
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

    if preferGpu {
      landmarker = try? buildLandmarker(modelData: modelData, delegate: .gpu)
      if landmarker == nil {
        NSLog("[PoseEngine] GPU PoseLandmarker init failed; trying CPU")
        landmarker = try buildLandmarker(modelData: modelData, delegate: .cpu)
      }
    } else {
      landmarker = try buildLandmarker(modelData: modelData, delegate: .cpu)
    }

    if landmarker == nil {
      throw NSError(
        domain: "PoseEngine",
        code: 2,
        userInfo: [NSLocalizedDescriptionKey: "Pose model failed to load (GPU and CPU)."]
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
    options.minPoseDetectionConfidence = 0.5
    options.minPosePresenceConfidence = 0.5
    options.minTrackingConfidence = 0.5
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
  }

  func dispose() {
    stateLock.lock()
    running = false
    inFlight = false
    stateLock.unlock()
    landmarker = nil
    loadedModelPath = nil
  }

  func detect(image: UIImage, timestampMs: Int64) {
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
      inFlight = true
    }
    let marker = landmarker
    stateLock.unlock()

    guard canRun, let marker else { return }

    do {
      let mpImage = try MPImage(uiImage: image)
      try marker.detectAsync(image: mpImage, timestampInMilliseconds: Int(timestampMs))
    } catch {
      stateLock.lock()
      inFlight = false
      stateLock.unlock()
      onError?(error.localizedDescription)
    }
  }

  private func emitDroppedFrame(timestampMs: Int64) {
    onLandmarks?([Double(timestampMs)])
  }

  private func handleResult(_ result: PoseLandmarkerResult, timestampMs: Int) {
    stateLock.lock()
    let shouldEmit = running
    let ts = Double(timestampMs > 0 ? timestampMs : submittedTimestampMs)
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
    stateLock.lock()
    inFlight = false
    stateLock.unlock()

    if let error = error {
      onError?(error.localizedDescription)
      return
    }
    guard let result else { return }
    handleResult(result, timestampInMilliseconds: timestampInMilliseconds)
  }
}