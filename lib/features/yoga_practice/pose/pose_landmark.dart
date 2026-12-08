import 'dart:typed_data';

const int kPoseLandmarkCount = 33;

/// One async detection result (timestamp first in native payload).
class PoseLandmarkFrame {
  const PoseLandmarkFrame({
    required this.timestampMs,
    required this.landmarks,
  });

  final int timestampMs;
  final List<PoseLandmark> landmarks;
}

class PoseLandmark {
  const PoseLandmark({
    required this.index,
    required this.x,
    required this.y,
    required this.z,
    required this.visibility,
    required this.presence,
  });

  final int index;
  final double x;
  final double y;
  final double z;
  final double visibility;
  final double presence;

  static PoseLandmarkFrame decodeFrame(Object? raw) {
    final data = _toDoubleList(raw);
    if (data == null || data.isEmpty) {
      return const PoseLandmarkFrame(timestampMs: 0, landmarks: []);
    }

    // [timestampMs, (x,y,z,vis,pres) × N]
    if (data.length >= 6 && (data.length - 1) % 5 == 0) {
      final ts = data[0].round();
      final landmarks = _decodeValues(Float64List.sublistView(data, 1));
      return PoseLandmarkFrame(timestampMs: ts, landmarks: landmarks);
    }
    if (data.length == 1) {
      return PoseLandmarkFrame(
        timestampMs: data[0].round(),
        landmarks: const [],
      );
    }

    return PoseLandmarkFrame(
      timestampMs: 0,
      landmarks: _decodeValues(data),
    );
  }

  static List<PoseLandmark> decode(Object? raw) => decodeFrame(raw).landmarks;

  static Float64List? _toDoubleList(Object? raw) {
    if (raw is Float64List) return raw;
    if (raw is Uint8List) return Float64List.view(raw.buffer);
    if (raw is! List || raw.isEmpty) return null;
    return Float64List.fromList(
      raw.map((e) => (e as num).toDouble()).toList(),
    );
  }

  static List<PoseLandmark> _decodeValues(Float64List data) {
    if (data.length < 5) return const [];
    final count = data.length ~/ 5;
    return List<PoseLandmark>.generate(count, (i) {
      final o = i * 5;
      return PoseLandmark(
        index: i,
        x: data[o],
        y: data[o + 1],
        z: data[o + 2],
        visibility: data[o + 3],
        presence: data[o + 4],
      );
    }, growable: false);
  }
}