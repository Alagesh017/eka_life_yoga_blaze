import 'package:camera/camera.dart';

import '../../../app/core/config/globals.dart';
import '../models/camera_performance_level.dart';

class CameraPerformanceSettings {
  static const String storageKey = 'camera_performance_level';

  static CameraPerformanceLevel load() {
    return CameraPerformanceLevel.fromStorage(
      Globals.sharedPreferences.getString(storageKey),
    );
  }

  static Future<void> save(CameraPerformanceLevel level) async {
    await Globals.sharedPreferences.setString(storageKey, level.storageValue);
  }

  static ResolutionPreset get resolutionPreset => load().resolutionPreset;

  static int get mlFrameStride => load().mlFrameStride;

  static int get poseDetectionTargetFps => load().poseDetectionTargetFps;

  static Duration get poseDetectionMinInterval =>
      load().poseDetectionMinInterval;

  static int get mlWarmupFrameCount => load().mlWarmupFrameCount;

  static double get overlaySmoothAlpha => load().overlaySmoothAlpha;

  static String get blazePoseModelAsset => load().blazePoseModelAsset;

  static bool get preferAccuratePoseModel => load().preferAccuratePoseModel;
}
