import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';

/// Legacy [CameraView._startAccuracyAnimation] (~70 ms) for smooth gauge motion.
class YogaAccuracyDisplayController {
  YogaAccuracyDisplayController();

  final ValueNotifier<double> displayed = ValueNotifier(0);
  Timer? _timer;
  double _target = 0;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 70), (_) => _tick());
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    displayed.dispose();
  }

  void _tick() {
    if (!YogaSequenceRuntime.isActiveSession) {
      final live = Calculation.accuracy.toDouble();
      if (displayed.value != live) displayed.value = live;
      return;
    }

    _target = Calculation.accuracy.toDouble();
    final current = displayed.value;
    double next = current;
    final gap = _target - current;

    if (_target == 0 && current > 0) {
      next = current - math.max(4.0, current * 0.18);
      if (next < 0) next = 0;
    } else if (gap.abs() < 0.5) {
      next = _target;
    } else if (gap > 0) {
      final step = math.max(3.5, math.min(10.0, gap * 0.28));
      next = current + step;
      if (next > _target) next = _target;
    } else {
      final step = math.max(3.0, math.min(8.0, (-gap) * 0.24));
      next = current - step;
      if (next < _target) next = _target;
    }

    if ((next - current).abs() < 0.05) {
      if (current != next) displayed.value = next;
      return;
    }
    displayed.value = next;
  }

  /// Sync displayed value when body tracking is lost (force zero).
  void forceDisplayed(int value) {
    displayed.value = value.clamp(0, 100).toDouble();
    _target = displayed.value;
  }
}
