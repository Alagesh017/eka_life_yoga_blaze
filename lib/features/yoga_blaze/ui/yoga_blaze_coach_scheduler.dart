import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../yoga/yoga_calculation/calculation.dart';

/// Red border alert: only accuracy **5–20%**, three blinks, then cooldown.
class YogaBlazeCoachScheduler {
  static const int alertMinAccuracy = 5;
  static const int alertMaxAccuracy = 20;
  static const Duration reburstCooldown = Duration(seconds: 14);

  bool visible = false;
  bool _burstActive = false;
  bool _coolingDown = false;
  Timer? _cooldownTimer;

  void sync({
    required double displayedAccuracy,
    required void Function(bool visible) onChanged,
    void Function(bool visible)? onCoachPulse,
    VoidCallback? onCoachEnd,
  }) {
    final inBand = _inAlertBand(displayedAccuracy);

    if (!inBand) {
      if (_burstActive || visible) {
        _burstActive = false;
        _setVisible(false, onChanged, onCoachPulse);
        onCoachEnd?.call();
      }
      return;
    }

    if (_burstActive || _coolingDown || visible) return;

    _burstActive = true;
    _setVisible(true, onChanged, onCoachPulse);
  }

  /// Called when [LowAccuracyCoachOverlay] finishes 3 blinks.
  void onBurstAnimationComplete(
    void Function(bool visible) onChanged,
    VoidCallback? onCoachEnd,
  ) {
    if (!_burstActive && !visible) return;
    _burstActive = false;
    _setVisible(false, onChanged, null);
    onCoachEnd?.call();
    _coolingDown = true;
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(reburstCooldown, () => _coolingDown = false);
  }

  void _setVisible(
    bool v,
    void Function(bool visible) onChanged,
    void Function(bool visible)? onCoachPulse,
  ) {
    if (visible == v) return;
    visible = v;
    onChanged(v);
    onCoachPulse?.call(v);
  }

  void reset() {
    _burstActive = false;
    _coolingDown = false;
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    visible = false;
  }

  void dispose() {
    reset();
  }

  static bool _inAlertBand(double displayedAcc) {
    if (!_bodyTracked()) return false;
    final displayed = displayedAcc.round().clamp(0, 100);
    final live = Calculation.accuracy.clamp(0, 100);
    final acc = live > 0 ? math.min(displayed, live) : displayed;
    return acc >= alertMinAccuracy && acc <= alertMaxAccuracy;
  }

  static bool _bodyTracked() {
    return Calculation.validFrameCount > Calculation.skipValidFrames;
  }
}
