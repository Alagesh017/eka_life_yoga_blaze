import 'dart:math' as math;
import 'dart:ui';

import '../../../yoga_practice/pose/pose_landmark.dart';
import '../../pose/eval_landmark_filter_config.dart';
import '../../pose/eval_landmark_stabilizer.dart';
import '../../yoga/yoga_angle_input.dart';
import 'landmark_benchmark_eval_mode.dart';
import 'landmark_recording_models.dart';

/// Collected metrics for one replay mode (measured fields only).
class LandmarkBenchmarkReport {
  LandmarkBenchmarkReport({
    required this.modeLabel,
    required this.totalReplayFrames,
    required this.processedFrames,
    required this.invalidFrames,
    required this.outOfOrderSkipped,
    required this.outlierRejections,
    required this.missingLandmarkFrames,
    required this.avgLandmarkDisplacement,
    required this.rmsLandmarkDisplacement,
    required this.jitterWrists,
    required this.jitterAnkles,
    required this.jitterShoulders,
    required this.jitterHips,
    required this.avgAngleVariation,
    required this.maxAngleVariation,
    required this.rmsAngleVariation,
    required this.staticHoldAngleRms,
    required this.avgResponseFrames,
    required this.avgResponseMs,
    required this.evalLatencyP50Us,
    required this.evalLatencyP95Us,
    required this.evalLatencyAvgUs,
    this.cpuUsageAvailable = false,
    this.memoryUsageAvailable = false,
    this.isSynthetic = false,
  });

  final String modeLabel;
  final int totalReplayFrames;
  final int processedFrames;
  final int invalidFrames;
  final int outOfOrderSkipped;
  final int outlierRejections;
  final int missingLandmarkFrames;
  final double avgLandmarkDisplacement;
  final double rmsLandmarkDisplacement;
  final double jitterWrists;
  final double jitterAnkles;
  final double jitterShoulders;
  final double jitterHips;
  final double avgAngleVariation;
  final double maxAngleVariation;
  final double rmsAngleVariation;
  final double staticHoldAngleRms;
  final double avgResponseFrames;
  final double avgResponseMs;
  final int evalLatencyP50Us;
  final int evalLatencyP95Us;
  final int evalLatencyAvgUs;
  final bool cpuUsageAvailable;
  final bool memoryUsageAvailable;
  final bool isSynthetic;
}

int benchmarkPercentile(List<int> samples, int p) {
  if (samples.isEmpty) return 0;
  final sorted = List<int>.from(samples)..sort();
  final idx =
      ((sorted.length - 1) * p / 100).round().clamp(0, sorted.length - 1);
  return sorted[idx];
}

List<double> yogaAngleVector(YogaAngleInput input) => [
      input.elbowShoulderHipLeft.toDouble(),
      input.elbowShoulderHipRight.toDouble(),
      input.shoulderElbowHipLeft.toDouble(),
      input.shoulderElbowHipRight.toDouble(),
      input.hipKneeAnkleLeft.toDouble(),
      input.hipKneeAnkleRight.toDouble(),
      input.shoulderHipElbowLeft.toDouble(),
      input.shoulderHipElbowRight.toDouble(),
      input.shoulderHipKneeLeft.toDouble(),
      input.shoulderHipKneeRight.toDouble(),
      input.elbowShoulderWristLeft.toDouble(),
      input.elbowShoulderWristRight.toDouble(),
      input.shoulderHipShoulder.toDouble(),
      input.shoulderElbowWristLeft.toDouble(),
      input.shoulderElbowWristRight.toDouble(),
      input.angleBetweenHands.toDouble(),
      input.angleBetweenLegs.toDouble(),
    ];

double _groupJitter(
  List<List<PoseLandmark>> history,
  Set<int> indices,
) {
  if (history.length < 2) return 0;
  final deltas = <double>[];
  for (var f = 1; f < history.length; f++) {
    for (final i in indices) {
      if (i >= history[f].length || i >= history[f - 1].length) continue;
      final a = history[f][i];
      final b = history[f - 1][i];
      final dx = a.x - b.x;
      final dy = a.y - b.y;
      deltas.add(math.sqrt(dx * dx + dy * dy));
    }
  }
  if (deltas.isEmpty) return 0;
  return deltas.reduce((a, b) => a + b) / deltas.length;
}

double _rms(List<double> values) {
  if (values.isEmpty) return 0;
  var sum = 0.0;
  for (final v in values) {
    sum += v * v;
  }
  return math.sqrt(sum / values.length);
}

YogaAngleInput? anglesForLandmarks({
  required List<PoseLandmark> landmarks,
  required RecordedLandmarkFrame frame,
  required Size canvasSize,
}) {
  final meta = frame.toMetadata();
  if (meta == null || landmarks.isEmpty) return null;
  return YogaAngleInput.fromMediaPipeWithMlKitMapping(
    landmarks: landmarks,
    frame: meta,
    canvasSize: canvasSize,
  );
}

/// Fold replay outputs into a [LandmarkBenchmarkReport].
LandmarkBenchmarkReport buildBenchmarkReport({
  required String modeLabel,
  required int totalReplayFrames,
  required EvalLandmarkFilterStats stats,
  required int invalidFrames,
  required List<List<PoseLandmark>> evalHistory,
  required List<YogaAngleInput?> angleHistory,
  required List<int> evalLatencyUs,
  required List<({int startIdx, double targetX, double targetY, int landmark})>
      stepEvents,
  required List<List<PoseLandmark>> rawFullHistory,
  required List<RecordedLandmarkFrame> recordedFrames,
  required bool isSynthetic,
}) {
  final displacements = <double>[];
  for (var f = 1; f < evalHistory.length; f++) {
    for (var i = 0; i < kPoseLandmarkCount; i++) {
      final dx = evalHistory[f][i].x - evalHistory[f - 1][i].x;
      final dy = evalHistory[f][i].y - evalHistory[f - 1][i].y;
      displacements.add(math.sqrt(dx * dx + dy * dy));
    }
  }
  final avgDisp = displacements.isEmpty
      ? 0.0
      : displacements.reduce((a, b) => a + b) / displacements.length;

  final angleDeltas = <double>[];
  var maxAngle = 0.0;
  for (var f = 1; f < angleHistory.length; f++) {
    final prev = angleHistory[f - 1];
    final cur = angleHistory[f];
    if (prev == null || cur == null) continue;
    final pv = yogaAngleVector(prev);
    final cv = yogaAngleVector(cur);
    for (var i = 0; i < pv.length; i++) {
      final d = (cv[i] - pv[i]).abs();
      angleDeltas.add(d);
      if (d > maxAngle) maxAngle = d;
    }
  }

  final responseFrames = <double>[];
  final responseMs = <double>[];
  for (final event in stepEvents) {
    if (event.startIdx >= rawFullHistory.length) continue;
    final target = event;
    for (var f = event.startIdx + 1; f < evalHistory.length; f++) {
      final lm = evalHistory[f][target.landmark];
      final dx = lm.x - target.targetX;
      final dy = lm.y - target.targetY;
      if (math.sqrt(dx * dx + dy * dy) <= 0.03) {
        responseFrames.add((f - event.startIdx).toDouble());
        final ts0 = recordedFrames[event.startIdx].timestampMs;
        final ts1 = recordedFrames[f].timestampMs;
        responseMs.add((ts1 - ts0).toDouble());
        break;
      }
    }
  }

  final staticRms = _staticHoldAngleRms(rawFullHistory, angleHistory);

  return LandmarkBenchmarkReport(
    modeLabel: modeLabel,
    totalReplayFrames: totalReplayFrames,
    processedFrames: stats.processedFrames,
    invalidFrames: invalidFrames,
    outOfOrderSkipped: stats.outOfOrderSkipped,
    outlierRejections: stats.outlierRejections,
    missingLandmarkFrames: stats.emptyInputFrames,
    avgLandmarkDisplacement: avgDisp,
    rmsLandmarkDisplacement: _rms(displacements),
    jitterWrists: _groupJitter(evalHistory, const {15, 16}),
    jitterAnkles: _groupJitter(evalHistory, const {27, 28}),
    jitterShoulders: _groupJitter(evalHistory, const {11, 12}),
    jitterHips: _groupJitter(evalHistory, const {23, 24}),
    avgAngleVariation: angleDeltas.isEmpty
        ? 0
        : angleDeltas.reduce((a, b) => a + b) / angleDeltas.length,
    maxAngleVariation: maxAngle,
    rmsAngleVariation: _rms(angleDeltas),
    staticHoldAngleRms: staticRms,
    avgResponseFrames: responseFrames.isEmpty
        ? double.nan
        : responseFrames.reduce((a, b) => a + b) / responseFrames.length,
    avgResponseMs: responseMs.isEmpty
        ? double.nan
        : responseMs.reduce((a, b) => a + b) / responseMs.length,
    evalLatencyP50Us: benchmarkPercentile(evalLatencyUs, 50),
    evalLatencyP95Us: benchmarkPercentile(evalLatencyUs, 95),
    evalLatencyAvgUs: evalLatencyUs.isEmpty
        ? 0
        : (evalLatencyUs.reduce((a, b) => a + b) / evalLatencyUs.length)
            .round(),
    isSynthetic: isSynthetic,
  );
}

double _staticHoldAngleRms(
  List<List<PoseLandmark>> rawHistory,
  List<YogaAngleInput?> angles,
) {
  if (rawHistory.length < 30 || angles.length < 30) return double.nan;
  const window = 30;
  const moveThreshold = 0.008;
  final segments = <List<double>>[];

  for (var start = 0; start + window < rawHistory.length; start++) {
    var moving = false;
    for (var f = start + 1; f < start + window; f++) {
      final dx = rawHistory[f][15].x - rawHistory[f - 1][15].x;
      final dy = rawHistory[f][15].y - rawHistory[f - 1][15].y;
      if (math.sqrt(dx * dx + dy * dy) > moveThreshold) {
        moving = true;
        break;
      }
    }
    if (moving) continue;

    final slice = <double>[];
    for (var f = start; f < start + window; f++) {
      final a = angles[f];
      if (a == null) continue;
      slice.addAll(yogaAngleVector(a));
    }
    if (slice.isNotEmpty) segments.add(slice);
  }

  if (segments.isEmpty) return double.nan;
  final flat = segments.expand((e) => e).toList();
  final mean = flat.reduce((a, b) => a + b) / flat.length;
  var sum = 0.0;
  for (final v in flat) {
    final d = v - mean;
    sum += d * d;
  }
  return math.sqrt(sum / flat.length);
}

EvalLandmarkFilterConfig configForBenchmarkMode(LandmarkBenchmarkEvalMode mode) {
  switch (mode) {
    case LandmarkBenchmarkEvalMode.raw:
      return EvalLandmarkFilterConfig.production();
    case LandmarkBenchmarkEvalMode.overlaySmoothed:
      return EvalLandmarkFilterConfig.production();
    case LandmarkBenchmarkEvalMode.oneEuro:
      return const EvalLandmarkFilterConfig(mode: EvalLandmarkFilterMode.oneEuro);
    case LandmarkBenchmarkEvalMode.adaptiveLowPass:
      return const EvalLandmarkFilterConfig(
        mode: EvalLandmarkFilterMode.adaptiveLowPass,
      );
  }
}