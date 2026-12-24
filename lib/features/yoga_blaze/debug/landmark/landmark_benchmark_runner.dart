import 'landmark_benchmark_eval_mode.dart';
import 'landmark_benchmark_metrics.dart';
import 'landmark_recording_models.dart';
import 'landmark_replay_engine.dart';

/// Runs all benchmark modes independently on the same recording.
class LandmarkBenchmarkRunner {
  const LandmarkBenchmarkRunner();

  static const modes = LandmarkBenchmarkEvalMode.values;

  Map<LandmarkBenchmarkEvalMode, LandmarkBenchmarkReport> runAll(
    LandmarkRecording recording,
  ) {
    final out = <LandmarkBenchmarkEvalMode, LandmarkBenchmarkReport>{};
    for (final mode in modes) {
      out[mode] = LandmarkReplayEngine(recording: recording, mode: mode).run();
    }
    return out;
  }
}