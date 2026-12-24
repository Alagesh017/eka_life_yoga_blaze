/// Evaluation paths compared by the debug landmark A/B harness.
///
/// Production uses [LandmarkBenchmarkEvalMode.raw] only.
enum LandmarkBenchmarkEvalMode {
  /// Native landmarks expanded to 33 (production eval path when filter pref is raw).
  raw,

  /// Overlay [PoseLandmarkStabilizer] output fed into angle mapping (harness only).
  overlaySmoothed,

  oneEuro,
  adaptiveLowPass,
}

extension LandmarkBenchmarkEvalModeLabel on LandmarkBenchmarkEvalMode {
  String get label => switch (this) {
        LandmarkBenchmarkEvalMode.raw => 'Raw eval',
        LandmarkBenchmarkEvalMode.overlaySmoothed => 'Overlay (harness)',
        LandmarkBenchmarkEvalMode.oneEuro => 'One Euro',
        LandmarkBenchmarkEvalMode.adaptiveLowPass => 'Adaptive low-pass',
      };
}