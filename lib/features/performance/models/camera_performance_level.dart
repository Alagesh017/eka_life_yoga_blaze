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

  /// Process every Nth camera frame for pose detection.
  int get mlFrameStride {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 8;
      case CameraPerformanceLevel.medium:
        return 5;
      case CameraPerformanceLevel.high:
        return 3;
    }
  }

  /// Frames to skip before showing pose overlay after camera start.
  int get mlWarmupFrameCount {
    switch (this) {
      case CameraPerformanceLevel.low:
        return 6;
      case CameraPerformanceLevel.medium:
        return 4;
      case CameraPerformanceLevel.high:
        return 3;
    }
  }

  /// Minimum time between skeleton repaints.
  Duration get overlayMinInterval {
    switch (this) {
      case CameraPerformanceLevel.low:
        return const Duration(milliseconds: 140);
      case CameraPerformanceLevel.medium:
        return const Duration(milliseconds: 100);
      case CameraPerformanceLevel.high:
        return const Duration(milliseconds: 66);
    }
  }

  bool get preferAccuratePoseModel => this == CameraPerformanceLevel.high;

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
