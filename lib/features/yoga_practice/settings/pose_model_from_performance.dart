import 'dart:io';

import '../../performance/models/camera_performance_level.dart';
import '../../performance/services/camera_performance_settings.dart';

class PoseModelSelection {
  const PoseModelSelection({
    required this.assetPath,
    required this.shortLabel,
    required this.useGpu,
  });

  final String assetPath;
  final String shortLabel;
  final bool useGpu;

  PoseModelSelection withUseGpu(bool gpu) => PoseModelSelection(
        assetPath: assetPath,
        shortLabel: shortLabel,
        useGpu: gpu,
      );

  static PoseModelSelection current() {
    final level = CameraPerformanceSettings.load();
    final asset = level.blazePoseModelAsset;
    final short = level == CameraPerformanceLevel.low ? 'Blaze lite' : 'Blaze full';
    final useGpu = !Platform.isAndroid && level != CameraPerformanceLevel.low;
    return PoseModelSelection(
      assetPath: asset,
      shortLabel: short,
      useGpu: useGpu,
    );
  }
}