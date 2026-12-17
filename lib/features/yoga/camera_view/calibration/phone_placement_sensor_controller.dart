import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'phone_calibration_config.dart';

/// Accelerometer + gyro monitoring for the pre-camera placement screen only.
class PhonePlacementSensorController extends ChangeNotifier {
  double _smoothedTiltDeg = 0;
  double _gyroMag = 0;

  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  Timer? _throttle;
  Timer? _placementReadyTimer;
  AccelerometerEvent? _lastAccel;

  bool sensorsAvailable = true;
  PhoneTiltHint tiltHint = PhoneTiltHint.adjust;

  DateTime? _correctSince;
  PhoneTiltHint? _lastNotifiedHint;
  bool _lastNotifiedCorrect = false;
  DateTime? _lastUiNotify;

  static const Duration _stableBeforeCountdown = Duration(milliseconds: 600);
  static const Duration _uiNotifyMinInterval = Duration(milliseconds: 120);

  double get tiltDegrees => _smoothedTiltDeg;

  /// 0 = too flat, 0.5 = target band, 1 = too upright (for bar animation).
  double get tiltVisualPosition {
    const lo = 35.0;
    const hi = 95.0;
    return ((_smoothedTiltDeg - lo) / (hi - lo)).clamp(0.0, 1.0);
  }

  bool get isMoving =>
      _gyroMag > PhoneCalibrationConfig.gyroMovementThreshold;

  bool get isInTargetBand {
    final t = _smoothedTiltDeg;
    return t >= PhoneCalibrationConfig.targetTiltMin &&
        t <= PhoneCalibrationConfig.targetTiltMax;
  }

  bool get isCorrectlyPlaced {
    if (!sensorsAvailable) return false;
    if (isMoving || !isInTargetBand) return false;
    if (_correctSince == null) return false;
    return DateTime.now().difference(_correctSince!) >= _stableBeforeCountdown;
  }

  void start() {
    _stop();
    try {
      _accelSub = accelerometerEventStream(
        samplingPeriod: PhoneCalibrationConfig.sensorSampleInterval,
      ).listen(_onAccel, onError: (_) => _markSensorsUnavailable());

      _gyroSub = gyroscopeEventStream(
        samplingPeriod: PhoneCalibrationConfig.sensorSampleInterval,
      ).listen(_onGyro, onError: (_) => _markSensorsUnavailable());
    } catch (_) {
      _markSensorsUnavailable();
    }
  }

  void _markSensorsUnavailable() {
    sensorsAvailable = false;
    _correctSince = null;
    notifyListeners();
  }

  void _onGyro(GyroscopeEvent event) {
    _gyroMag = math.sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
  }

  void _onAccel(AccelerometerEvent event) {
    _lastAccel = event;
    _throttle ??= Timer(PhoneCalibrationConfig.sensorSampleInterval, () {
      _throttle = null;
      _processAccel();
    });
  }

  double _tiltFromGravity(double x, double y, double z) {
    final g = math.sqrt(x * x + y * y + z * z);
    if (g < 3) return _smoothedTiltDeg;
    final horizontal = math.sqrt(x * x + y * y);
    final tiltRad = math.atan2(
      horizontal,
      z.abs().clamp(0.001, double.infinity),
    );
    return tiltRad * 180 / math.pi;
  }

  void _processAccel() {
    final e = _lastAccel;
    if (e == null) return;

    final raw = _tiltFromGravity(e.x, e.y, e.z);
    _smoothedTiltDeg +=
        PhoneCalibrationConfig.accelSmoothAlpha * (raw - _smoothedTiltDeg);

    final now = DateTime.now();
    if (isMoving) {
      tiltHint = PhoneTiltHint.holdStill;
      _resetPlacementTimer();
    } else if (_smoothedTiltDeg > PhoneCalibrationConfig.targetTiltMax + 4) {
      tiltHint = PhoneTiltHint.tiltBack;
      _resetPlacementTimer();
    } else if (_smoothedTiltDeg < PhoneCalibrationConfig.targetTiltMin - 4) {
      tiltHint = PhoneTiltHint.pullBottomAway;
      _resetPlacementTimer();
    } else if (isInTargetBand) {
      tiltHint = PhoneTiltHint.hold;
      _correctSince ??= now;
      _placementReadyTimer ??= Timer(_stableBeforeCountdown, () {
        _placementReadyTimer = null;
        _lastNotifiedCorrect = false;
        _notifyUiIfNeeded();
      });
    } else {
      tiltHint = PhoneTiltHint.adjust;
      _resetPlacementTimer();
    }

    _notifyUiIfNeeded();
  }

  void _notifyUiIfNeeded() {
    final placed = isCorrectlyPlaced;
    final hintChanged = tiltHint != _lastNotifiedHint;
    final placedChanged = placed != _lastNotifiedCorrect;
    final now = DateTime.now();

    if (hintChanged || placedChanged) {
      _lastNotifiedHint = tiltHint;
      _lastNotifiedCorrect = placed;
      _lastUiNotify = now;
      notifyListeners();
      return;
    }

    if (_lastUiNotify == null ||
        now.difference(_lastUiNotify!) >= _uiNotifyMinInterval) {
      _lastUiNotify = now;
      notifyListeners();
    }
  }

  String get subInstruction {
    switch (tiltHint) {
      case PhoneTiltHint.pullBottomAway:
        return 'Pull the bottom of the phone away from you';
      case PhoneTiltHint.tiltBack:
        return 'Lean the phone slightly back against the wall';
      case PhoneTiltHint.holdStill:
        return 'Hold the phone still';
      case PhoneTiltHint.hold:
        return 'Perfect — keep holding…';
      case PhoneTiltHint.adjust:
        return 'Pull the bottom of the phone away from you';
    }
  }

  void _resetPlacementTimer() {
    _correctSince = null;
    _placementReadyTimer?.cancel();
    _placementReadyTimer = null;
  }

  void _stop() {
    _accelSub?.cancel();
    _gyroSub?.cancel();
    _accelSub = null;
    _gyroSub = null;
    _throttle?.cancel();
    _throttle = null;
    _lastAccel = null;
    _resetPlacementTimer();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}

enum PhoneTiltHint {
  adjust,
  pullBottomAway,
  tiltBack,
  holdStill,
  hold,
}