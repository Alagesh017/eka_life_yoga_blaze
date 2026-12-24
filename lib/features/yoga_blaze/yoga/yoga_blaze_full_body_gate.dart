import '../../yoga_practice/pose/pose_landmark.dart';

/// Requires head-to-toe landmarks inside the frame before accuracy / hold count.
abstract final class YogaBlazeFullBodyGate {
  static const double _edgeMargin = 0.07;
  static const double _minConfidence = 0.45;

  /// Blaze / MediaPipe pose indices.
  static const List<int> _required = [
    0, // nose
    11,
    12, // shoulders
    23,
    24, // hips
    25,
    26, // knees
    27,
    28, // ankles
  ];

  static bool qualifies(List<PoseLandmark> landmarks) {
    if (landmarks.isEmpty) return false;

    final byIndex = <int, PoseLandmark>{
      for (final l in landmarks) l.index: l,
    };

    for (final idx in _required) {
      final l = byIndex[idx];
      if (l == null) return false;
      final conf = l.visibility > l.presence ? l.visibility : l.presence;
      if (conf < _minConfidence) return false;
      if (l.x < _edgeMargin || l.x > 1.0 - _edgeMargin) return false;
      if (l.y < _edgeMargin || l.y > 1.0 - _edgeMargin) return false;
    }
    return true;
  }
}
