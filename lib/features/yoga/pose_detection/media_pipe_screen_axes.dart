import 'dart:math' as math;
import 'dart:ui';

import 'package:camera/camera.dart';

import '../../yoga_practice/pose/pose_landmark.dart' as mp;
import '../painter/coordinates_translator.dart';
import 'pose_image_rotation.dart';

const int kPoseScreenAxisCount = 33;
/// Matches legacy [PosePainter.confidenceThreshold] for angle parity with ML Kit.
const double kMlKitConfidenceThreshold = 0.65;

double mediaPipeLandmarkConfidence(mp.PoseLandmark lm) =>
    math.max(lm.visibility, lm.presence);

/// Fills [xAxisData]/[yAxisData] like legacy [PosePainter] + ML Kit translator.
void fillMediaPipeScreenAxes({
  required List<mp.PoseLandmark> landmarks,
  required Size bufferImageSize,
  required Size orientedPixelSize,
  required Size canvasSize,
  required PoseImageRotation rotation,
  required CameraLensDirection cameraLensDirection,
  required List<int> xAxisData,
  required List<int> yAxisData,
  double visibilityThreshold = kMlKitConfidenceThreshold,
}) {
  assert(xAxisData.length == kPoseScreenAxisCount);
  assert(yAxisData.length == kPoseScreenAxisCount);

  xAxisData.fillRange(0, kPoseScreenAxisCount, 0);
  yAxisData.fillRange(0, kPoseScreenAxisCount, 0);

  for (final lm in landmarks) {
    final i = lm.index;
    if (i < 0 || i >= kPoseScreenAxisCount) continue;
    if (mediaPipeLandmarkConfidence(lm) < visibilityThreshold) continue;

    final px = lm.x * orientedPixelSize.width;
    final py = lm.y * orientedPixelSize.height;

    final tx = translateX(
      px,
      canvasSize,
      bufferImageSize,
      rotation,
      cameraLensDirection,
    );
    final ty = translateY(
      py,
      canvasSize,
      bufferImageSize,
      rotation,
      cameraLensDirection,
    );

    xAxisData[i] = tx.toInt();
    yAxisData[i] = ty.toInt();
  }
}