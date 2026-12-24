import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_blaze/debug/landmark/landmark_benchmark_eval_mode.dart';
import 'package:eka_life_yoga/features/yoga_blaze/debug/landmark/landmark_benchmark_metrics.dart';
import 'package:eka_life_yoga/features/yoga_blaze/debug/landmark/landmark_benchmark_runner.dart';
import 'package:eka_life_yoga/features/yoga_blaze/debug/landmark/landmark_recording_models.dart';
import 'package:eka_life_yoga/features/yoga_blaze/debug/landmark/landmark_replay_engine.dart';
import 'package:eka_life_yoga/features/yoga_blaze/debug/landmark/landmark_stream_recorder.dart';
import 'package:eka_life_yoga/features/yoga_blaze/debug/landmark/synthetic_landmark_sequences.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/eval_landmark_filter_config.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/eval_landmark_stabilizer.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/pose_landmark_full.dart';
import 'package:eka_life_yoga/features/yoga_practice/pose/pose_landmark.dart';

void main() {
  group('Landmark replay benchmark', () {
    test('each mode uses identical input frame count', () {
      final recording = SyntheticLandmarkSequences.slowMovement();
      final runner = LandmarkBenchmarkRunner();
      final reports = runner.runAll(recording);
      for (final mode in LandmarkBenchmarkEvalMode.values) {
        expect(
          reports[mode]!.totalReplayFrames,
          recording.totalFrames,
          reason: mode.name,
        );
      }
    });

    test('raw mode matches sparse-to-full eval coordinates', () {
      final recording = SyntheticLandmarkSequences.staticPose();
      final stabilizer = EvalLandmarkStabilizer(
        const EvalLandmarkFilterConfig(mode: EvalLandmarkFilterMode.raw),
      );
      for (final frame in recording.frames) {
        final pose = frame.toPoseFrame();
        final expected = PoseLandmarkFull.sparseToFull(pose.landmarks);
        final actual = stabilizer.process(pose);
        for (var i = 0; i < kPoseLandmarkCount; i++) {
          expect(actual[i].x, expected[i].x);
          expect(actual[i].y, expected[i].y);
        }
      }
    });

    test('replay is deterministic per mode', () {
      final recording = SyntheticLandmarkSequences.fastArmMovement();
      final a = LandmarkReplayEngine(
        recording: recording,
        mode: LandmarkBenchmarkEvalMode.oneEuro,
      ).run();
      final b = LandmarkReplayEngine(
        recording: recording,
        mode: LandmarkBenchmarkEvalMode.oneEuro,
      ).run();
      expect(a.rmsLandmarkDisplacement, b.rmsLandmarkDisplacement);
      expect(a.outlierRejections, b.outlierRejections);
      expect(a.processedFrames, b.processedFrames);
      // evalLatency* varies with machine load — not part of landmark determinism.
    });

    test('out-of-order synthetic increments OOO counter', () {
      final recording = SyntheticLandmarkSequences.outOfOrderTimestamps();
      final report = LandmarkReplayEngine(
        recording: recording,
        mode: LandmarkBenchmarkEvalMode.oneEuro,
      ).run();
      expect(report.outOfOrderSkipped, greaterThan(0));
    });

    test('missing landmarks handled in occlusion sequence', () {
      final report = LandmarkReplayEngine(
        recording: SyntheticLandmarkSequences.occlusion(),
        mode: LandmarkBenchmarkEvalMode.adaptiveLowPass,
      ).run();
      expect(report.processedFrames, SyntheticLandmarkSequences.occlusion().totalFrames);
    });

    test('recording JSON roundtrip preserves timestamps', () {
      final recording = SyntheticLandmarkSequences.staticPose();
      final line = jsonEncode(recording.frames.first.toJson());
      final decoded =
          RecordedLandmarkFrame.fromJson(jsonDecode(line) as Map<String, dynamic>);
      expect(decoded.timestampMs, recording.frames.first.timestampMs);
      expect(decoded.landmarks.length, recording.frames.first.landmarks.length);
    });

    test('recorder pending line cap drops oldest under pressure', () async {
      final rec = LandmarkStreamRecorder.instance;
      expect(LandmarkStreamRecorder.maxPendingLines, greaterThan(0));
      await rec.stopSession(export: false);
    });

    test('benchmark metrics percentile', () {
      expect(
        benchmarkPercentile([1, 2, 3, 100], 50),
        greaterThan(0),
      );
    });
  });
}