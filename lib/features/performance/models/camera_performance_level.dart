import 'package:camera/camera.dart';

enum CameraPerformanceLevel {
  low,
  medium,
  high;

  String get label {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 'LOW';
      case CameraPerformanceLevel.medium:
        return 'MEDIUM';
      case CameraPerformanceLevel.high:
        return 'HIGH';
    }
  }

  String get storageValue => name;

  String get description {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 'Camera performance is high and quality is low. Best for older or slower devices.';
      case CameraPerformanceLevel.medium:
        return 'Camera quality and performance look normal. Recommended for most devices.';
      case CameraPerformanceLevel.high:
        return 'Camera quality is high, but performance may drop on some devices.';
    }
  }

  ResolutionPreset get resolutionPreset {
    switch (this) {
      case CameraPerformanceLevel.low:
        return ResolutionPreset.low;
      case CameraPerformanceLevel.medium:
        return ResolutionPreset.medium;
      case CameraPerformanceLevel.high:
        return ResolutionPreset.high;
    }
  }

  /// Target pose inference rate (Blaze camera uses [poseDetectionMinInterval]).
  int get poseDetectionTargetFps {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 10;
      case CameraPerformanceLevel.medium:
      case CameraPerformanceLevel.high:
        return 15;
    }
  }

  Duration get poseDetectionMinInterval =>
      Duration(microseconds: 1000000 ~/ poseDetectionTargetFps);

  /// Legacy stride for [CameraView] (approximate; Blaze uses time-based cap).
  int get mlFrameStride {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 4;
      case CameraPerformanceLevel.medium:
        return 3;
      case CameraPerformanceLevel.high:
        return 2;
    }
  }

  /// Frames to skip before showing pose overlay after camera start.
  int get mlWarmupFrameCount {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 4;
      case CameraPerformanceLevel.medium:
        return 3;
      case CameraPerformanceLevel.high:
        return 2;
    }
  }

  /// Per-frame lerp toward latest pose (higher = snappier overlay on low devices).
  double get overlaySmoothAlpha {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 0.62;
      case CameraPerformanceLevel.medium:
        return 0.58;
      case CameraPerformanceLevel.high:
        return 0.52;
    }
  }

  bool get preferAccuratePoseModel => this != CameraPerformanceLevel.low;

  /// MediaPipe BlazePose model bundled in [assets/modal].
  String get blazePoseModelAsset {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 'assets/modal/pose_landmarker_lite.task';
      case CameraPerformanceLevel.medium:
      case CameraPerformanceLevel.high:
        return 'assets/modal/pose_landmarker_full.task';
    }
  }

  static CameraPerformanceLevel fromStorage(String? value) {
    switch (value) {
      case 'low':
        return CameraPerformanceLevel.low;
      case 'high':
        return CameraPerformanceLevel.high;
      case 'medium':
      default:
        return CameraPerformanceLevel.medium;
    }
  }
}
