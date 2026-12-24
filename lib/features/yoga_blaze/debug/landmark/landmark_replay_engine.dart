import 'dart:ui';

import '../../../performance/models/camera_performance_level.dart';
import '../../pose/eval_landmark_stabilizer.dart';
import '../../pose/pose_landmark_full.dart';
import '../../yoga/pose_landmark_stabilizer.dart';
import '../../yoga/yoga_angle_input.dart';
import '../../../yoga_practice/pose/pose_landmark.dart';
import 'landmark_benchmark_eval_mode.dart';
import 'landmark_benchmark_metrics.dart';
import 'landmark_recording_models.dart';

/// Deterministic replay of a recorded landmark sequence for one eval mode.
class LandmarkReplayEngine {
  LandmarkReplayEngine({
  required this.recording,
  required this.mode,
    CameraPerformanceLevel performanceLevel = CameraPerformanceLevel.medium,
  }) : _performance = performanceLevel;

  final LandmarkRecording recording;
  final LandmarkBenchmarkEvalMode mode;
  final CameraPerformanceLevel _performance;

  LandmarkBenchmarkReport run() {
    final stats = EvalLandmarkFilterStats();
    final filterConfig = configForBenchmarkMode(mode);
    final evalStabilizer = EvalLandmarkStabilizer(filterConfig, stats);
    final overlayStabilizer = PoseLandmarkStabilizer.forBlazePerformance(
      _performance,
    );

    evalStabilizer.reset();
    overlayStabilizer.reset();
    stats.reset();

    final frames = recording.frames;
    final canvas = _resolveCanvas(frames);
    final evalHistory = <List<PoseLandmark>>[];
    final rawFullHistory = <List<PoseLandmark>>[];
    final angleHistory = <YogaAngleInput?>[];
    final evalLatencyUs = <int>[];
    final stepEvents =
        <({int startIdx, double targetX, double targetY, int landmark})>[];
    var invalidFrames = 0;

    List<PoseLandmark>? prevRawFull;

    for (var i = 0; i < frames.length; i++) {
      final recorded = frames[i];
      final poseFrame = recorded.toPoseFrame();
      final rawFull = PoseLandmarkFull.sparseToFull(poseFrame.landmarks);
      rawFullHistory.add(rawFull);

      if (prevRawFull != null) {
        _detectStepEvents(
          index: i,
          prev: prevRawFull,
          cur: rawFull,
          stepEvents: stepEvents,
        );
      }
      prevRawFull = rawFull;

      final sw = Stopwatch()..start();
      final List<PoseLandmark> evalLandmarks;
      switch (mode) {
        case LandmarkBenchmarkEvalMode.raw:
          evalLandmarks = evalStabilizer.process(poseFrame);
        case LandmarkBenchmarkEvalMode.overlaySmoothed:
          evalLandmarks = overlayStabilizer.process(poseFrame);
          stats.processedFrames++;
        case LandmarkBenchmarkEvalMode.oneEuro:
        case LandmarkBenchmarkEvalMode.adaptiveLowPass:
          evalLandmarks = evalStabilizer.process(poseFrame);
      }
      sw.stop();
      evalLatencyUs.add(sw.elapsedMicroseconds);

      evalHistory.add(evalLandmarks);
      final angles = anglesForLandmarks(
        landmarks: evalLandmarks,
        frame: recorded,
        canvasSize: canvas,
      );
      if (angles == null && poseFrame.landmarks.isNotEmpty) {
        invalidFrames++;
      }
      angleHistory.add(angles);
    }

    return buildBenchmarkReport(
      modeLabel: mode.label,
      totalReplayFrames: frames.length,
      stats: stats,
      invalidFrames: invalidFrames,
      evalHistory: evalHistory,
      angleHistory: angleHistory,
      evalLatencyUs: evalLatencyUs,
      stepEvents: stepEvents,
      rawFullHistory: rawFullHistory,
      recordedFrames: frames,
      isSynthetic: recording.isSynthetic,
    );
  }

  static Size _resolveCanvas(List<RecordedLandmarkFrame> frames) {
    for (final f in frames) {
      final c = f.canvasSize;
      if (c != null && c.width > 0 && c.height > 0) return c;
    }
    return const Size(360, 640);
  }

  static void _detectStepEvents({
    required int index,
    required List<PoseLandmark> prev,
    required List<PoseLandmark> cur,
    required List<
            ({int startIdx, double targetX, double targetY, int landmark})>
        stepEvents,
  }) {
    const watch = [15, 16, 27, 28];
    for (final lm in watch) {
      final dx = cur[lm].x - prev[lm].x;
      final dy = cur[lm].y - prev[lm].y;
      final dist = dx * dx + dy * dy;
      if (dist >= 0.12 * 0.12) {
        stepEvents.add((
          startIdx: index - 1,
          targetX: cur[lm].x,
          targetY: cur[lm].y,
          landmark: lm,
        ));
      }
    }
  }
}