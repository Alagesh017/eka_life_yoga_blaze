import 'package:flutter/foundation.dart';

import '../../yoga_practice/pose/pose_landmark.dart';
import '../monitoring/yoga_performance_monitor.dart';
import '../yoga/yoga_landmark_pipeline.dart';

/// Orchestrates yoga evaluation off the UI layer. Preserves [runBackendYogaFromLandmarks]
/// and [Calculation.processYogaAngleInput] semantics.
class AccuracyEvaluationManager {
  int _sessionGeneration = 0;

  int get sessionGeneration => _sessionGeneration;

  /// Bump when switching yoga pose, camera, or restarting the eval pipeline.
  void bumpSessionGeneration() {
    _sessionGeneration++;
  }

  Future<void> evaluate({
    required PoseLandmarkFrame landmarkFrame,
    required String exerciseTitle,
    int? yogaCodeId,
    required int evalGeneration,
  }) async {
    if (evalGeneration != _sessionGeneration) {
      YogaPerformanceMonitor.recordStaleAccuracyRejected();
      return;
    }

    final sw = Stopwatch()..start();
    try {
      await runBackendYogaFromLandmarks(
        landmarkFrame: landmarkFrame,
        exerciseTitle: exerciseTitle,
        yogaCodeId: yogaCodeId,
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('AccuracyEvaluationManager: $e\n$st');
      }
    } finally {
      sw.stop();
      YogaPerformanceMonitor.recordEvalDurationMs(sw.elapsedMilliseconds);
    }
  }
}
