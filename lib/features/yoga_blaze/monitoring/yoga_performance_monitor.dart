import 'package:flutter/foundation.dart';

/// Debug-only timing and FPS counters for the production Blaze camera pipeline.
abstract final class YogaPerformanceMonitor {
  static bool enabled = kDebugMode;

  static int cameraFrames = 0;
  static int submittedFrames = 0;
  static int coalescedSkips = 0;
  static int landmarkEvents = 0;
  static int droppedAccuracy = 0;
  static String evalLandmarkFilterMode = 'raw';
  static String overlayLandmarkMode = 'responsive';
  static String lowLightInferenceMode = 'off';
  static double lastInferenceMeanLuma = 0;
  static int lastFrameAgeMs = 0;
  static int lastOverlayProcessMs = 0;

  static final List<int> _prepareCopyMs = [];
  static final List<int> _preprocessMs = [];
  static final List<int> _evalMs = [];
  static final List<int> _overlayProcessMs = [];
  static final List<int> _frameAgeMs = [];
  static int _lastLogMs = 0;

  static void recordCameraFrame() {
    if (!enabled) return;
    cameraFrames++;
    _maybeLog();
  }

  static void recordFrameCoalesced() {
    if (!enabled) return;
    coalescedSkips++;
  }

  static void recordSubmittedFrame({required int prepareCopyMs}) {
    if (!enabled) return;
    submittedFrames++;
    _pushSample(_prepareCopyMs, prepareCopyMs, cap: 120);
  }

  static void recordLandmarkEvent() {
    if (!enabled) return;
    landmarkEvents++;
  }

  static void recordOverlayDelivery({
    required int frameTimestampMs,
    required int overlayProcessMs,
  }) {
    if (!enabled) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final age = (now - frameTimestampMs).clamp(0, 60000);
    lastFrameAgeMs = age;
    lastOverlayProcessMs = overlayProcessMs;
    _pushSample(_frameAgeMs, age, cap: 120);
    _pushSample(_overlayProcessMs, overlayProcessMs, cap: 120);
  }

  static int percentileOfFrameAge(int p) => _percentile(_frameAgeMs, p);

  static int percentileOfOverlayProcess(int p) => _percentile(_overlayProcessMs, p);

  static void recordEvalDurationMs(int ms) {
    if (!enabled) return;
    _pushSample(_evalMs, ms, cap: 120);
  }

  static void recordInferencePreprocessMs(int ms) {
    if (!enabled) return;
    _pushSample(_preprocessMs, ms, cap: 120);
  }

  static void recordStaleAccuracyRejected() {
    if (!enabled) return;
    droppedAccuracy++;
  }

  static int percentileOfPrepareCopy(int p) => _percentile(_prepareCopyMs, p);

  static int percentileOfPreprocess(int p) => _percentile(_preprocessMs, p);

  static int percentileOfEval(int p) => _percentile(_evalMs, p);

  static double averagePrepareCopyMs() => _average(_prepareCopyMs);

  static double averageEvalMs() => _average(_evalMs);

  static double _average(List<int> samples) {
    if (samples.isEmpty) return 0;
    return samples.reduce((a, b) => a + b) / samples.length;
  }

  static void reset() {
    cameraFrames = 0;
    submittedFrames = 0;
    coalescedSkips = 0;
    landmarkEvents = 0;
    droppedAccuracy = 0;
    _prepareCopyMs.clear();
    _preprocessMs.clear();
    _evalMs.clear();
    _overlayProcessMs.clear();
    _frameAgeMs.clear();
    lowLightInferenceMode = 'off';
    lastInferenceMeanLuma = 0;
    lastFrameAgeMs = 0;
    lastOverlayProcessMs = 0;
    overlayLandmarkMode = 'responsive';
    _lastLogMs = 0;
  }

  static void _maybeLog() {
    if (!enabled) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastLogMs < 5000) return;
    _lastLogMs = now;
    debugPrint(
      '[YogaPerf] cam=$cameraFrames submit=$submittedFrames '
      'coalesce=$coalescedSkips landmarks=$landmarkEvents '
      'staleEval=$droppedAccuracy '
      'copyP50=${_percentile(_prepareCopyMs, 50)}ms '
      'preP50=${_percentile(_preprocessMs, 50)}ms '
      'evalP50=${_percentile(_evalMs, 50)}ms '
      'evalP95=${_percentile(_evalMs, 95)}ms '
      'overlay=${overlayLandmarkMode} '
      'frameAgeP50=${_percentile(_frameAgeMs, 50)}ms '
      'coalesce=$coalescedSkips '
      'lowLight=$lowLightInferenceMode luma=${lastInferenceMeanLuma.toStringAsFixed(2)}',
    );
  }

  static int _percentile(List<int> samples, int p) {
    if (samples.isEmpty) return 0;
    final sorted = List<int>.from(samples)..sort();
    final idx =
        ((sorted.length - 1) * p / 100).round().clamp(0, sorted.length - 1);
    return sorted[idx];
  }

  static void _pushSample(List<int> buf, int value, {required int cap}) {
    buf.add(value);
    while (buf.length > cap) {
      buf.removeAt(0);
    }
  }
}
