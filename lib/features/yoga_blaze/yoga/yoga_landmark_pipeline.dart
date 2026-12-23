import 'package:flutter/foundation.dart';

import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga_practice/pose/pose_inference_frame.dart';
import '../../yoga_practice/pose/pose_landmark.dart';
import 'yoga_angle_input.dart';
import 'yoga_canvas_metrics.dart';
import '../../yoga/pose_detection/media_pipe_screen_axes.dart';
import 'yoga_detection_helpers.dart';
import 'yoga_wrist_screen_sync.dart';

/// Landmarks → ML Kit canvas axes → backend `main(...)` via [Calculation].
Future<void> runBackendYogaFromLandmarks({
  required PoseLandmarkFrame landmarkFrame,
  required String exerciseTitle,
  int? yogaCodeId,
  double visibilityThreshold = kMlKitConfidenceThreshold,
}) {
  final landmarks = landmarkFrame.landmarks;
  if (landmarks.isEmpty) {
    return Calculation.processYogaAngleInput(
      YogaAngleInput.empty,
      exerciseTitle,
      yogaCodeId: yogaCodeId,
      bodyMissing: true,
      allowBriefBodyHold: true,
    );
  }

  final frameMeta =
      PoseInferenceFrameRegistry.take(landmarkFrame.timestampMs);
  if (frameMeta == null) {
    if (kDebugMode) {
      debugPrint(
        'PosePipeline: no frame metadata for ts=${landmarkFrame.timestampMs}; '
        'skipping accuracy (stale or unmatched async result).',
      );
    }
    return Future.value();
  }

  final input = YogaAngleInput.fromMediaPipeWithMlKitMapping(
    landmarks: landmarks,
    frame: frameMeta,
    canvasSize: YogaCanvasMetrics.accuracyCanvasSize,
    visibilityThreshold: visibilityThreshold,
    yogaCodeId: yogaCodeId,
  );

  syncCalculationWristScreenCoords(
    landmarks: landmarks,
    frame: frameMeta,
  );

  if (!yogaHasBody(input)) {
    return Calculation.processYogaAngleInput(
      YogaAngleInput.empty,
      exerciseTitle,
      yogaCodeId: yogaCodeId,
      bodyMissing: true,
      allowBriefBodyHold: true,
    );
  }

  return Calculation.processYogaAngleInput(
    input,
    exerciseTitle,
    yogaCodeId: yogaCodeId,
  );
}