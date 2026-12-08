import 'dart:ui';

import 'pose_image_rotation.dart';

/// Metadata for a camera frame sent to BlazePose (replaces ML Kit [InputImage]).
class CameraPoseFrame {
  final Size size;
  final PoseImageRotation rotation;

  /// Raw planes for native MediaPipe (Android).
  final List<Map<String, dynamic>>? planes;
  final int? width;
  final int? height;
  final String? format;
  final int? rotationDegrees;

  const CameraPoseFrame({
    required this.size,
    required this.rotation,
    this.planes,
    this.width,
    this.height,
    this.format,
    this.rotationDegrees,
  });
}