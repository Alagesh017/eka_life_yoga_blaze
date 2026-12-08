import '../../yoga_blaze/yoga/yoga_landmark_pipeline.dart';
import '../../yoga/pose_detection/media_pipe_screen_axes.dart';
import 'pose_landmark.dart';

/// Landmarks → ML Kit canvas axes → backend dart_eval `main(...)`.
void feedYogaAccuracy({
  required PoseLandmarkFrame landmarkFrame,
  required String exerciseTitle,
  int? yogaCodeId,
  double visibilityThreshold = kMlKitConfidenceThreshold,
}) {
  runBackendYogaFromLandmarks(
    landmarkFrame: landmarkFrame,
    exerciseTitle: exerciseTitle,
    yogaCodeId: yogaCodeId,
    visibilityThreshold: visibilityThreshold,
  );
}