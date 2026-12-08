import 'dart:io';

import 'package:camera/camera.dart';
import 'package:device_info_plus/device_info_plus.dart';

import '../../../performance/services/camera_performance_settings.dart';

/// Device-specific camera tuning (Android 16+ needs stricter handling).
class AndroidCameraTuning {
  static int? sdkInt;
  static bool _initialized = false;

  static Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    if (!isAndroid) return;
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      sdkInt = info.version.sdkInt;
    } catch (_) {
      sdkInt = null;
    }
  }

  static bool get isAndroid => Platform.isAndroid;

  /// Android 16 = API 36+
  static bool get isAndroid16Plus => isAndroid && (sdkInt ?? 0) >= 36;

  /// Android 13–15 (API 33–35) — occasional camera races.
  static bool get isModernAndroid => isAndroid && (sdkInt ?? 0) >= 33;

  static ResolutionPreset get resolutionPreset =>
      CameraPerformanceSettings.resolutionPreset;

  /// Rear camera + ML Kit: use a lower preset to avoid buffer stalls / black preview.
  static ResolutionPreset resolutionForLens(CameraLensDirection lens) {
    var preset = resolutionPreset;
    if (preset == ResolutionPreset.max ||
        preset == ResolutionPreset.ultraHigh ||
        preset == ResolutionPreset.veryHigh ||
        preset == ResolutionPreset.high) {
      preset = ResolutionPreset.medium;
    }
    if (isAndroid && lens == CameraLensDirection.back) {
      if (isAndroid16Plus) return ResolutionPreset.low;
      if (preset == ResolutionPreset.medium) return ResolutionPreset.low;
    }
    return preset;
  }

  static Duration get extraDelayWhenOpeningRearLens => Duration(
        milliseconds: isAndroid16Plus ? 350 : (isModernAndroid ? 220 : 120),
      );

  static int mlStrideBonusForLens(CameraLensDirection lens) {
    if (lens == CameraLensDirection.back) {
      return isAndroid16Plus ? 5 : 3;
    }
    return isAndroid16Plus ? 2 : 0;
  }

  /// CameraX (camera 0.11+) streams YUV420; [camera_image_utils] converts for ML Kit.
  static ImageFormatGroup get imageFormatGroup {
    if (!isAndroid) return ImageFormatGroup.bgra8888;
    return ImageFormatGroup.yuv420;
  }

  static Duration get afterStopImageStreamDelay => Duration(
        milliseconds: isAndroid16Plus ? 480 : (isModernAndroid ? 360 : 280),
      );

  static Duration get afterDisposeDelay => Duration(
        milliseconds: isAndroid16Plus ? 200 : (isModernAndroid ? 160 : 120),
      );

  static Duration get beforeNewControllerDelay => Duration(
        milliseconds: isAndroid16Plus ? 420 : (isModernAndroid ? 320 : 260),
      );

  static Duration get afterInitializeBeforeImageStream => Duration(
        milliseconds: isAndroid16Plus ? 320 : (isModernAndroid ? 220 : 160),
      );

  /// Process every Nth camera frame (reduces flicker / native buffer pressure).
  static int get frameStride => isAndroid16Plus ? 2 : (isModernAndroid ? 2 : 1);

  static int get mlWarmupFrameCount =>
      isAndroid16Plus ? 24 : (isModernAndroid ? 18 : 15);

  /// Fully stop camera on background for API 36+ (session is killed aggressively).
  static bool get stopCameraOnBackground => isAndroid16Plus;

  static int get imageStreamRetryAttempts => isAndroid16Plus ? 3 : 2;
}
