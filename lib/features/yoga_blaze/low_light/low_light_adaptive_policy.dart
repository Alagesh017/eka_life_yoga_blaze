/// Dart mirror of [LowLightAdaptiveGate] for unit tests (same thresholds/alpha).
class LowLightAdaptivePolicy {
  LowLightAdaptivePolicy({
    this.enterLuma = 0.28,
    this.exitLuma = 0.36,
    this.smoothAlpha = 0.18,
  });

  final double enterLuma;
  final double exitLuma;
  final double smoothAlpha;

  bool enhancing = false;
  double smoothedLuma = 0.5;

  void reset() {
    enhancing = false;
    smoothedLuma = 0.5;
  }

  bool update(double meanLuma) {
    smoothedLuma += (meanLuma - smoothedLuma) * smoothAlpha;
    if (!enhancing && smoothedLuma < enterLuma) enhancing = true;
    if (enhancing && smoothedLuma > exitLuma) enhancing = false;
    return enhancing;
  }
}