import '../../yoga_practice/pose/pose_landmark.dart';

/// Lightweight per-landmark deadband for overlay jitter (not eval).
class OverlayMicroStabilizer {
  OverlayMicroStabilizer({this.deadband = defaultDeadband});

  /// Normalized coordinate deadband (validated starting range 0.003–0.006).
  static const double defaultDeadband = 0.0045;

  final double deadband;

  List<PoseLandmark>? _held;

  List<PoseLandmark> apply(List<PoseLandmark> input) {
    if (input.isEmpty) {
      _held = null;
      return const [];
    }
    if (input.length != kPoseLandmarkCount) {
      return input;
    }

    if (_held == null || _held!.length != kPoseLandmarkCount) {
      _held = List<PoseLandmark>.from(input);
      return _held!;
    }

    final out = List<PoseLandmark>.generate(kPoseLandmarkCount, (i) {
      final raw = input[i];
      final prev = _held![i];
      final conf = _confidence(raw);
      if (conf < 0.15) {
        return PoseLandmark(
          index: i,
          x: raw.x,
          y: raw.y,
          z: raw.z,
          visibility: raw.visibility,
          presence: raw.presence,
        );
      }
      final dx = raw.x - prev.x;
      final dy = raw.y - prev.y;
      final dz = raw.z - prev.z;
      final dist = (dx * dx + dy * dy + dz * dz);
      if (dist < deadband * deadband) {
        return prev.copyVis(raw);
      }
      return raw;
    }, growable: false);

    _held = out;
    return out;
  }

  void reset() {
    _held = null;
  }

  static double _confidence(PoseLandmark l) =>
      l.visibility > l.presence ? l.visibility : l.presence;
}

extension on PoseLandmark {
  PoseLandmark copyVis(PoseLandmark next) => PoseLandmark(
        index: index,
        x: x,
        y: y,
        z: z,
        visibility: next.visibility,
        presence: next.presence,
      );
}