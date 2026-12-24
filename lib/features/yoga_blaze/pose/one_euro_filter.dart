import 'dart:math' as math;

/// 1D One Euro Filter — timestamp [t] in seconds.
class OneEuroFilter1D {
  OneEuroFilter1D({
    required this.minCutoff,
    required this.beta,
    required this.derivativeCutoff,
  });

  final double minCutoff;
  final double beta;
  final double derivativeCutoff;

  double _x = 0;
  double _dx = 0;
  bool _initialized = false;

  void reset() => _initialized = false;

  double filter(double value, double tSeconds, double? tPrevSeconds) {
    if (!_initialized || tPrevSeconds == null) {
      _initialized = true;
      _x = value;
      _dx = 0;
      return value;
    }

    final dt = (tSeconds - tPrevSeconds).clamp(1e-6, 0.5);
    final dx = (value - _x) / dt;
    final edr = _smooth(dx, _dx, _alpha(derivativeCutoff, dt));
    _dx = edr;

    final cutoff = minCutoff + beta * edr.abs();
    _x = _smooth(value, _x, _alpha(cutoff, dt));
    return _x;
  }

  double _alpha(double cutoff, double dt) {
    final tau = 1.0 / (2 * math.pi * cutoff);
    return 1.0 / (1.0 + tau / dt);
  }

  double _smooth(double value, double prev, double alpha) =>
      alpha * value + (1.0 - alpha) * prev;
}