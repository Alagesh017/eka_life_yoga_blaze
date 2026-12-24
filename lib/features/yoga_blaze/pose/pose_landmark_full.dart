import '../../yoga_practice/pose/pose_landmark.dart';

/// Shared sparse → 33-landmark expansion (overlay + eval pipelines).
abstract final class PoseLandmarkFull {
  static List<PoseLandmark> sparseToFull(List<PoseLandmark> raw) {
    final out = List<PoseLandmark>.generate(
      kPoseLandmarkCount,
      (i) => PoseLandmark(
        index: i,
        x: 0,
        y: 0,
        z: 0,
        visibility: 0,
        presence: 0,
      ),
      growable: false,
    );
    for (var i = 0; i < raw.length; i++) {
      final l = raw[i];
      final idx =
          l.index >= 0 && l.index < kPoseLandmarkCount ? l.index : i;
      if (idx < kPoseLandmarkCount) {
        out[idx] = PoseLandmark(
          index: idx,
          x: l.x,
          y: l.y,
          z: l.z,
          visibility: l.visibility,
          presence: l.presence,
        );
      }
    }
    return out;
  }
}