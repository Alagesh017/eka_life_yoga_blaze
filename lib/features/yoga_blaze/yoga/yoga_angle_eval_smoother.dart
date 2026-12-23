import '../../performance/models/camera_performance_level.dart';
import '../../performance/services/camera_performance_settings.dart';
import 'yoga_angle_input.dart';

/// Stabilizes joint angles before backend `main(...)` — Blaze jitter & brief dropouts.
abstract final class YogaAngleEvalSmoother {
  YogaAngleEvalSmoother._();

  static final List<YogaAngleInput> _window = [];
  static YogaAngleInput? _lastGood;

  static void reset() {
    _window.clear();
    _lastGood = null;
  }

  static YogaAngleInput prepare(YogaAngleInput raw) {
    final level = CameraPerformanceSettings.load();
    final maxLen = level.angleMedianWindow;

    _window.add(raw);
    while (_window.length > maxLen) {
      _window.removeAt(0);
    }

    final merged = _window.length == 1
        ? raw
        : _medianInput(_window);

    final tolerated = _applyTolerance(merged, level);
    if (yogaAngleInputHasLimbData(tolerated)) {
      _lastGood = tolerated;
    } else if (_lastGood != null) {
      return _lastGood!;
    }
    return tolerated;
  }

  static bool yogaAngleInputHasLimbData(YogaAngleInput i) {
    final vals = [
      i.shoulderHipKneeLeft,
      i.shoulderHipKneeRight,
      i.hipKneeAnkleLeft,
      i.hipKneeAnkleRight,
    ];
    return vals.where((a) => a > 0).length >= 2;
  }

  static YogaAngleInput _medianInput(List<YogaAngleInput> samples) {
    int med(int Function(YogaAngleInput) pick) {
      final v = samples.map(pick).where((a) => a > 0).toList()..sort();
      if (v.isEmpty) return 0;
      return v[v.length ~/ 2];
    }

    final latest = samples.last;
    return YogaAngleInput(
      elbowShoulderHipLeft: med((i) => i.elbowShoulderHipLeft),
      elbowShoulderHipRight: med((i) => i.elbowShoulderHipRight),
      shoulderElbowHipLeft: med((i) => i.shoulderElbowHipLeft),
      shoulderElbowHipRight: med((i) => i.shoulderElbowHipRight),
      hipKneeAnkleLeft: med((i) => i.hipKneeAnkleLeft),
      hipKneeAnkleRight: med((i) => i.hipKneeAnkleRight),
      shoulderHipElbowLeft: med((i) => i.shoulderHipElbowLeft),
      shoulderHipElbowRight: med((i) => i.shoulderHipElbowRight),
      shoulderHipKneeLeft: med((i) => i.shoulderHipKneeLeft),
      shoulderHipKneeRight: med((i) => i.shoulderHipKneeRight),
      elbowShoulderWristLeft: med((i) => i.elbowShoulderWristLeft),
      elbowShoulderWristRight: med((i) => i.elbowShoulderWristRight),
      shoulderHipShoulder: med((i) => i.shoulderHipShoulder),
      shoulderElbowWristLeft: med((i) => i.shoulderElbowWristLeft),
      shoulderElbowWristRight: med((i) => i.shoulderElbowWristRight),
      angleBetweenHands: med((i) => i.angleBetweenHands),
      angleBetweenLegs: med((i) => i.angleBetweenLegs),
      areBothHandsAboveNose: latest.areBothHandsAboveNose,
      isAnyHandAboveNose: latest.isAnyHandAboveNose,
      isAnyLegAboveNose: latest.isAnyLegAboveNose,
    );
  }

  /// Soft deadband + lift borderline limb reads above backend "incomplete" cutoffs.
  static YogaAngleInput _applyTolerance(
    YogaAngleInput in_,
    CameraPerformanceLevel level,
  ) {
    final t = level.angleDeadbandDegrees;
    final floor = level.incompleteAngleFloor;

    int limb(int v) {
      if (v <= 0) return v;
      var x = _quantize(v, t);
      if (v < floor && v >= floor - level.incompleteAngleGrace) {
        x = floor;
      }
      return x;
    }

    int align(int v) {
      if (v <= 0) return v;
      return _quantize(v, level.alignmentDeadbandDegrees);
    }

    return YogaAngleInput(
      elbowShoulderHipLeft: limb(in_.elbowShoulderHipLeft),
      elbowShoulderHipRight: limb(in_.elbowShoulderHipRight),
      shoulderElbowHipLeft: limb(in_.shoulderElbowHipLeft),
      shoulderElbowHipRight: limb(in_.shoulderElbowHipRight),
      hipKneeAnkleLeft: limb(in_.hipKneeAnkleLeft),
      hipKneeAnkleRight: limb(in_.hipKneeAnkleRight),
      shoulderHipElbowLeft: limb(in_.shoulderHipElbowLeft),
      shoulderHipElbowRight: limb(in_.shoulderHipElbowRight),
      shoulderHipKneeLeft: limb(in_.shoulderHipKneeLeft),
      shoulderHipKneeRight: limb(in_.shoulderHipKneeRight),
      elbowShoulderWristLeft: limb(in_.elbowShoulderWristLeft),
      elbowShoulderWristRight: limb(in_.elbowShoulderWristRight),
      shoulderHipShoulder: limb(in_.shoulderHipShoulder),
      shoulderElbowWristLeft: limb(in_.shoulderElbowWristLeft),
      shoulderElbowWristRight: limb(in_.shoulderElbowWristRight),
      angleBetweenHands: align(in_.angleBetweenHands),
      angleBetweenLegs: align(in_.angleBetweenLegs),
      areBothHandsAboveNose: in_.areBothHandsAboveNose,
      isAnyHandAboveNose: in_.isAnyHandAboveNose,
      isAnyLegAboveNose: in_.isAnyLegAboveNose,
    );
  }

  static int _quantize(int angle, int step) {
    if (step <= 1) return angle;
    return ((angle + step ~/ 2) ~/ step) * step;
  }
}