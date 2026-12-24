import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';

import '../../../yoga_practice/pose/pose_inference_frame.dart';
import '../../../yoga_practice/pose/pose_landmark.dart';

const int kLandmarkRecordingFormatVersion = 1;

/// One recorded frame (sparse landmarks — no interpolation).
class RecordedLandmarkFrame {
  const RecordedLandmarkFrame({
    required this.sequence,
    required this.timestampMs,
    required this.landmarks,
    this.bufferWidth,
    this.bufferHeight,
    this.rotationDegrees,
    this.lensDirection,
    this.modelLabel,
    this.canvasWidth,
    this.canvasHeight,
    this.lightingScenario,
    this.inferenceMeanLuma,
  });

  final int sequence;
  final int timestampMs;
  final List<PoseLandmark> landmarks;
  final int? bufferWidth;
  final int? bufferHeight;
  final int? rotationDegrees;
  final CameraLensDirection? lensDirection;
  final String? modelLabel;
  final double? canvasWidth;
  final double? canvasHeight;
  final String? lightingScenario;
  final double? inferenceMeanLuma;

  PoseLandmarkFrame toPoseFrame() => PoseLandmarkFrame(
        timestampMs: timestampMs,
        landmarks: landmarks,
      );

  PoseFrameMetadata? toMetadata() {
    if (bufferWidth == null ||
        bufferHeight == null ||
        rotationDegrees == null ||
        lensDirection == null) {
      return null;
    }
    return PoseFrameMetadata(
      timestampMs: timestampMs,
      bufferWidth: bufferWidth!,
      bufferHeight: bufferHeight!,
      rotationDegrees: rotationDegrees!,
      lensDirection: lensDirection!,
    );
  }

  Size? get canvasSize {
    if (canvasWidth == null || canvasHeight == null) return null;
    return Size(canvasWidth!, canvasHeight!);
  }

  Map<String, dynamic> toJson() => {
        'v': kLandmarkRecordingFormatVersion,
        'seq': sequence,
        'ts': timestampMs,
        if (modelLabel != null) 'model': modelLabel,
        if (bufferWidth != null) 'bufW': bufferWidth,
        if (bufferHeight != null) 'bufH': bufferHeight,
        if (rotationDegrees != null) 'rot': rotationDegrees,
        if (lensDirection != null) 'lens': _lensToString(lensDirection!),
        if (canvasWidth != null) 'canvasW': canvasWidth,
        if (canvasHeight != null) 'canvasH': canvasHeight,
        if (lightingScenario != null) 'lighting': lightingScenario,
        if (inferenceMeanLuma != null) 'meanLuma': inferenceMeanLuma,
        'lms': landmarks
            .map(
              (l) => {
                'i': l.index,
                'x': l.x,
                'y': l.y,
                'z': l.z,
                'vis': l.visibility,
                'pres': l.presence,
              },
            )
            .toList(),
      };

  static RecordedLandmarkFrame fromJson(Map<String, dynamic> json) {
    final rawLms = json['lms'] as List<dynamic>? ?? const [];
    final landmarks = rawLms.map((e) {
      final m = e as Map<String, dynamic>;
      return PoseLandmark(
        index: (m['i'] as num).toInt(),
        x: (m['x'] as num).toDouble(),
        y: (m['y'] as num).toDouble(),
        z: (m['z'] as num).toDouble(),
        visibility: (m['vis'] as num).toDouble(),
        presence: (m['pres'] as num).toDouble(),
      );
    }).toList();

    return RecordedLandmarkFrame(
      sequence: (json['seq'] as num).toInt(),
      timestampMs: (json['ts'] as num).toInt(),
      landmarks: landmarks,
      bufferWidth: (json['bufW'] as num?)?.toInt(),
      bufferHeight: (json['bufH'] as num?)?.toInt(),
      rotationDegrees: (json['rot'] as num?)?.toInt(),
      lensDirection: _lensFromString(json['lens'] as String?),
      modelLabel: json['model'] as String?,
      canvasWidth: (json['canvasW'] as num?)?.toDouble(),
      canvasHeight: (json['canvasH'] as num?)?.toDouble(),
      lightingScenario: json['lighting'] as String?,
      inferenceMeanLuma: (json['meanLuma'] as num?)?.toDouble(),
    );
  }
}

class LandmarkRecording {
  LandmarkRecording({
    required this.name,
    required this.frames,
    this.isSynthetic = false,
    this.sourcePath,
  });

  final String name;
  final List<RecordedLandmarkFrame> frames;
  final bool isSynthetic;
  final String? sourcePath;

  int get totalFrames => frames.length;

  String toJsonl() => frames.map((f) => jsonEncode(f.toJson())).join('\n');

  static Future<LandmarkRecording> loadJsonlFile(
    File file, {
    String? name,
  }) async {
    final lines = await file.readAsLines();
    final frames = <RecordedLandmarkFrame>[];
    for (final line in lines) {
      if (line.trim().isEmpty) continue;
      frames.add(RecordedLandmarkFrame.fromJson(
        jsonDecode(line) as Map<String, dynamic>,
      ));
    }
    frames.sort((a, b) => a.sequence.compareTo(b.sequence));
    return LandmarkRecording(
      name: name ?? file.uri.pathSegments.last,
      frames: frames,
      sourcePath: file.path,
    );
  }

  static LandmarkRecording fromFrames({
    required String name,
    required List<RecordedLandmarkFrame> frames,
    bool isSynthetic = false,
  }) =>
      LandmarkRecording(
        name: name,
        frames: List.unmodifiable(frames),
        isSynthetic: isSynthetic,
      );
}

String _lensToString(CameraLensDirection d) => switch (d) {
      CameraLensDirection.front => 'front',
      CameraLensDirection.back => 'back',
      CameraLensDirection.external => 'external',
    };

CameraLensDirection? _lensFromString(String? v) => switch (v) {
      'front' => CameraLensDirection.front,
      'back' => CameraLensDirection.back,
      'external' => CameraLensDirection.external,
      _ => null,
    };