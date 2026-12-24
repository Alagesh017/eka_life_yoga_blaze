import 'dart:ui';

import 'package:camera/camera.dart';

import '../../yoga/painter/coordinates_translator.dart';
import '../../yoga/pose_detection/media_pipe_screen_axes.dart';
import '../../yoga/pose_detection/pose_image_rotation.dart';
import '../../yoga_practice/pose/pose_landmark.dart';

/// Blaze vs legacy translator parity on oriented pixel coordinates.
abstract final class CoordinatePipelineParity {
  static void fillBlazeAxes({
    required List<PoseLandmark> landmarks,
    required Size bufferSize,
    required Size orientedSize,
    required Size canvasSize,
    required PoseImageRotation rotation,
    required CameraLensDirection lens,
    required List<int> xOut,
    required List<int> yOut,
    double visibilityThreshold = 0,
  }) {
    fillMediaPipeScreenAxes(
      landmarks: landmarks,
      bufferImageSize: bufferSize,
      orientedPixelSize: orientedSize,
      canvasSize: canvasSize,
      rotation: rotation,
      cameraLensDirection: lens,
      xAxisData: xOut,
      yAxisData: yOut,
      visibilityThreshold: visibilityThreshold,
    );
  }

  static void fillLegacyTranslatorAxes({
    required List<PoseLandmark> landmarks,
    required Size bufferSize,
    required Size orientedSize,
    required Size canvasSize,
    required PoseImageRotation rotation,
    required CameraLensDirection lens,
    required List<int> xOut,
    required List<int> yOut,
    double visibilityThreshold = 0,
  }) {
    xOut.fillRange(0, kPoseScreenAxisCount, 0);
    yOut.fillRange(0, kPoseScreenAxisCount, 0);
    for (final lm in landmarks) {
      final i = lm.index;
      if (i < 0 || i >= kPoseScreenAxisCount) continue;
      if (mediaPipeLandmarkConfidence(lm) < visibilityThreshold) continue;
      final px = lm.x * orientedSize.width;
      final py = lm.y * orientedSize.height;
      xOut[i] = translateX(
        px,
        canvasSize,
        bufferSize,
        rotation,
        lens,
      ).toInt();
      yOut[i] = translateY(
        py,
        canvasSize,
        bufferSize,
        rotation,
        lens,
      ).toInt();
    }
  }
}