import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../pose_detection/pose_compat.dart';
import '../pose_detection/pose_image_rotation.dart';
import '../../../styles/themes/app_colors.dart';
import '../yoga_calculation/calculation.dart';
import 'coordinates_translator.dart';

class PosePainter extends CustomPainter {
  PosePainter(
    this.exerciseTitle,
    this.exerciseImgPath,
    this.poses,
    this.imageSize,
    this.rotation,
    this.cameraLensDirection, {
    this.yogaCodeId,
  });

  final String exerciseTitle;
  final String exerciseImgPath;
  final List<Pose> poses;
  final Size imageSize;
  final PoseImageRotation rotation;
  final CameraLensDirection cameraLensDirection;
  final int? yogaCodeId;

  final List<int> xAxisData = List.filled(33, 0);
  final List<int> yAxisData = List.filled(33, 0);

  static const double confidenceThreshold = 0.65;

  /// Last overlay layout size (used for accuracy when not in [paint]).
  static Size lastCanvasSize = const Size(360, 640);

  static void _collectLandmarks({
    required List<Pose> poses,
    required Size imageSize,
    required Size canvasSize,
    required PoseImageRotation rotation,
    required CameraLensDirection cameraLensDirection,
    required List<int> xAxisData,
    required List<int> yAxisData,
    Canvas? draw,
    Paint? paint,
  }) {
    for (final pose in poses) {
      for (final entry in pose.landmarks.entries) {
        final landmark = entry.value;
        if (landmark.likelihood < confidenceThreshold) continue;

        final translatedX = translateX(
          landmark.x,
          canvasSize,
          imageSize,
          rotation,
          cameraLensDirection,
        );
        final translatedY = translateY(
          landmark.y,
          canvasSize,
          imageSize,
          rotation,
          cameraLensDirection,
        );

        final index = entry.key.index;
        xAxisData[index] = translatedX.toInt();
        yAxisData[index] = translatedY.toInt();

        if (draw != null && paint != null) {
          draw.drawCircle(Offset(translatedX, translatedY), 1.5, paint);
        }
      }
    }
  }

  static Future<void> runAccuracyPipeline({
    required List<Pose> poses,
    required String exerciseTitle,
    required Size imageSize,
    required PoseImageRotation rotation,
    required CameraLensDirection cameraLensDirection,
    int? yogaCodeId,
  }) {
    final xAxisData = List<int>.filled(33, 0);
    final yAxisData = List<int>.filled(33, 0);
    _collectLandmarks(
      poses: poses,
      imageSize: imageSize,
      canvasSize: lastCanvasSize,
      rotation: rotation,
      cameraLensDirection: cameraLensDirection,
      xAxisData: xAxisData,
      yAxisData: yAxisData,
    );
    return Calculation.processLandmarkData(
      xAxisData,
      yAxisData,
      exerciseTitle,
      yogaCodeId: yogaCodeId,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    lastCanvasSize = size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = AppColors.white;

    xAxisData.fillRange(0, xAxisData.length, 0);
    yAxisData.fillRange(0, yAxisData.length, 0);

    _collectLandmarks(
      poses: poses,
      imageSize: imageSize,
      canvasSize: size,
      rotation: rotation,
      cameraLensDirection: cameraLensDirection,
      xAxisData: xAxisData,
      yAxisData: yAxisData,
      draw: canvas,
      paint: paint,
    );

  }

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) {
    return oldDelegate.imageSize != imageSize || oldDelegate.poses != poses;
  }
}
