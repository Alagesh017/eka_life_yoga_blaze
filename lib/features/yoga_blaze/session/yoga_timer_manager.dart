import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../yoga/yoga_calculation/calculation.dart';
import 'yoga_session_snapshot.dart';

/// Session elapsed + optional auto-advance. Hold timing uses [Calculation.timer].
class YogaTimerManager {
  YogaTimerManager();

  final ValueNotifier<int> sessionElapsedSeconds = ValueNotifier(0);
  final ValueNotifier<int?> autoAdvanceCountdown = ValueNotifier<int?>(null);

  Timer? _sessionElapsedTimer;
  Timer? _autoAdvanceTimer;
  bool _disposed = false;

  /// Hold stopwatch — not duplicated here.
  Stopwatch get holdStopwatch => Calculation.timer;

  void startSessionElapsed() {
    if (_disposed) return;
    _sessionElapsedTimer?.cancel();
    _sessionElapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      sessionElapsedSeconds.value = sessionElapsedSeconds.value + 1;
    });
  }

  void pauseSessionElapsed() {
    _sessionElapsedTimer?.cancel();
    _sessionElapsedTimer = null;
  }

  void resumeSessionElapsed() {
    if (_sessionElapsedTimer != null) return;
    startSessionElapsed();
  }

  void resetSessionElapsed() {
    sessionElapsedSeconds.value = 0;
  }

  void resetHoldTimer() {
    holdStopwatch
      ..stop()
      ..reset();
  }

  void cancelAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
    autoAdvanceCountdown.value = null;
  }

  /// Legacy [CameraView._startAutoAdvanceCountdown] — 5 second countdown.
  ///
  /// Not enabled in production Blaze: legacy defined this but had **no callers**.
  /// Wire only behind an explicit product flag if auto-advance is approved.
  void startAutoAdvanceCountdown({
    required VoidCallback onComplete,
    int seconds = 5,
  }) {
    if (_disposed) return;
    cancelAutoAdvance();
    autoAdvanceCountdown.value = seconds;
    _autoAdvanceTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_disposed) {
        t.cancel();
        return;
      }
      final current = autoAdvanceCountdown.value ?? 0;
      if (current <= 1) {
        t.cancel();
        _autoAdvanceTimer = null;
        autoAdvanceCountdown.value = null;
        onComplete();
      } else {
        autoAdvanceCountdown.value = current - 1;
      }
    });
  }

  YogaSessionSnapshot captureSnapshot() {
    return YogaSessionSnapshot(
      holdSeconds: holdStopwatch.elapsed.inSeconds,
      sessionElapsedSeconds: sessionElapsedSeconds.value,
      maxAccuracy: Calculation.maxAccuracy,
      liveAccuracy: Calculation.accuracy,
    );
  }

  void dispose() {
    _disposed = true;
    pauseSessionElapsed();
    cancelAutoAdvance();
    sessionElapsedSeconds.dispose();
    autoAdvanceCountdown.dispose();
  }
}
