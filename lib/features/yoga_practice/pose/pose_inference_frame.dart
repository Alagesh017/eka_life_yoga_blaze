import 'dart:ui';

import 'package:camera/camera.dart';

import '../../yoga/pose_detection/pose_image_rotation.dart';

/// Metadata for one camera frame submitted to MediaPipe (matches native detect).
class PoseFrameMetadata {
  PoseFrameMetadata({
    required this.timestampMs,
    required this.bufferWidth,
    required this.bufferHeight,
    required this.rotationDegrees,
    required this.lensDirection,
  });

  final int timestampMs;
  final int bufferWidth;
  final int bufferHeight;
  final int rotationDegrees;
  final CameraLensDirection lensDirection;

  Size get bufferSize =>
      Size(bufferWidth.toDouble(), bufferHeight.toDouble());

  /// Bitmap dimensions after Kotlin rotation (MediaPipe normalized space).
  Size get orientedPixelSize => PoseOrientedImageSize.fromBuffer(
        bufferSize,
        rotationDegrees,
      );

  PoseImageRotation get rotation =>
      PoseImageRotationDegrees.fromDegrees(rotationDegrees);
}

/// Oriented width/height for normalized landmark → pixel reconstruction.
abstract final class PoseOrientedImageSize {
  static Size fromBuffer(Size bufferSize, int rotationDegrees) {
    final r = rotationDegrees % 360;
    if (r == 90 || r == 270) {
      return Size(bufferSize.height, bufferSize.width);
    }
    return bufferSize;
  }
}

/// Pairs async landmark results with the frame that produced them.
abstract final class PoseInferenceFrameRegistry {
  static final Map<int, PoseFrameMetadata> _pending = {};

  static const int _maxPending = 32;

  static void register(PoseFrameMetadata metadata) {
    _pending[metadata.timestampMs] = metadata;
    while (_pending.length > _maxPending) {
      final oldest = _pending.keys.reduce((a, b) => a < b ? a : b);
      _pending.remove(oldest);
    }
  }

  /// Returns metadata for this result timestamp and removes it from the queue.
  static PoseFrameMetadata? take(int timestampMs) {
    final meta = _match(timestampMs);
    if (meta == null) return null;
    _pending.remove(meta.timestampMs);
    return meta;
  }

  /// Debug recording only — does not consume registry entries used by evaluation.
  static PoseFrameMetadata? peekForRecording(int timestampMs) => _match(timestampMs);

  static void clear() => _pending.clear();

  static PoseFrameMetadata? _match(int timestampMs) {
    if (timestampMs > 0) {
      final exact = _pending[timestampMs];
      if (exact != null) return exact;

      const slackMs = 300;
      int? bestKey;
      var bestDelta = slackMs + 1;
      for (final key in _pending.keys) {
        final delta = (key - timestampMs).abs();
        if (delta <= slackMs && delta < bestDelta) {
          bestDelta = delta;
          bestKey = key;
        }
      }
      if (bestKey != null) return _pending[bestKey];
    }

    if (_pending.isEmpty) return null;
    final oldest = _pending.keys.reduce((a, b) => a < b ? a : b);
    return _pending[oldest];
  }
}