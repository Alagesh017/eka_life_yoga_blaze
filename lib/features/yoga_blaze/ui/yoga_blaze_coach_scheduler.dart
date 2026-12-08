import 'dart:async';

import 'dart:math' as math;

import '../../yoga/yoga_calculation/calculation.dart';

/// Reference image flash: 2s on, then 5s until next flash while pose is still wrong.
class YogaBlazeCoachScheduler {
  static const Duration pulseVisible = Duration(seconds: 2);
  static const Duration repeatInterval = Duration(seconds: 5);
  static const int _correctAccuracyMin = 51;

  bool visible = false;
  bool _inLowBand = false;
  Timer? _repeat;
  Timer? _hide;

  void sync({
    required double displayedAccuracy,
    required void Function(bool visible) onChanged,
  }) {
    final shouldWarn = _shouldWarn(displayedAccuracy);

    if (!shouldWarn) {
      _inLowBand = false;
      _stopTimers();
      _setVisible(false, onChanged);
      return;
    }

    if (_repeat != null) return;

    _inLowBand = true;
    _pulse(onChanged);
    _repeat = Timer.periodic(repeatInterval, (_) {
      if (!_inLowBand) return;
      _pulse(onChanged);
    });
  }

  void _pulse(void Function(bool visible) onChanged) {
    if (!_inLowBand) return;
    _setVisible(true, onChanged);
    _hide?.cancel();
    _hide = Timer(pulseVisible, () {
      _setVisible(false, onChanged);
    });
  }

  void _setVisible(bool v, void Function(bool visible) onChanged) {
    if (visible == v) return;
    visible = v;
    onChanged(v);
  }

  void reset() {
    _inLowBand = false;
    _stopTimers();
    visible = false;
  }

  void dispose() {
    _inLowBand = false;
    _stopTimers();
    visible = false;
  }

  void _stopTimers() {
    _repeat?.cancel();
    _repeat = null;
    _hide?.cancel();
    _hide = null;
  }

  static bool _shouldWarn(double displayedAcc) {
    if (!_bodyTracked()) return false;

    final displayed = displayedAcc.round().clamp(0, 100);
    final live = Calculation.accuracy.clamp(0, 100);
    final acc = live > 0 ? math.min(displayed, live) : displayed;

    if (_poseIsGood(acc)) return false;
    if (Calculation.annotationType == 'false') return true;
    final r = Calculation.res.toLowerCase().trim();
    if (r == 'incomplete' || r == 'fix position') return true;
    return acc <= 50;
  }

  static bool _bodyTracked() {
    return Calculation.validFrameCount > Calculation.skipValidFrames;
  }

  static bool _poseIsGood(int acc) {
    final r = Calculation.res.toLowerCase().trim();
    if (r == 'good') return true;
    if (r == 'incomplete') return false;
    return acc >= _correctAccuracyMin;
  }
}