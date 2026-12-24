/// Captured immediately before async work (camera dispose, API) to avoid timer drift.
class YogaSessionSnapshot {
  const YogaSessionSnapshot({
    required this.holdSeconds,
    required this.sessionElapsedSeconds,
    required this.maxAccuracy,
    required this.liveAccuracy,
  });

  final int holdSeconds;
  final int sessionElapsedSeconds;
  final int maxAccuracy;
  final int liveAccuracy;

  int get effectiveAccuracy =>
      maxAccuracy > liveAccuracy ? maxAccuracy : liveAccuracy;
}
