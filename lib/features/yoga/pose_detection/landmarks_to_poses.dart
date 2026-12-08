import 'dart:ui';

import '../../yoga_practice/pose/pose_inference_frame.dart';
import '../../yoga_practice/pose/pose_landmark.dart' as mp;
import 'media_pipe_screen_axes.dart';
import 'pose_compat.dart';

/// MediaPipe normalized landmarks → legacy [Pose] map (oriented image pixel coords).
List<Pose> posesFromMediaPipeLandmarks(
  List<mp.PoseLandmark> landmarks,
  double imageWidth,
  double imageHeight, {
  int rotationDegrees = 0,
}) {
  if (landmarks.isEmpty || imageWidth <= 0 || imageHeight <= 0) return [];

  final oriented = PoseOrientedImageSize.fromBuffer(
    Size(imageWidth, imageHeight),
    rotationDegrees,
  );

  final map = <PoseLandmarkType, PoseLandmark>{};
  for (final lm in landmarks) {
    if (lm.index < 0 || lm.index >= PoseLandmarkType.values.length) continue;
    if (mediaPipeLandmarkConfidence(lm) < kMlKitConfidenceThreshold) continue;
    final type = PoseLandmarkType.values[lm.index];
    map[type] = PoseLandmark(
      x: lm.x * oriented.width,
      y: lm.y * oriented.height,
      z: lm.z,
      likelihood: mediaPipeLandmarkConfidence(lm),
    );
  }
  if (map.isEmpty) return [];
  return [Pose(landmarks: map)];
}