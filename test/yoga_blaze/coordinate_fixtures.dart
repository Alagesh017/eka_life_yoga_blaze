import 'package:camera/camera.dart';
import 'package:eka_life_yoga/features/yoga_practice/pose/pose_inference_frame.dart';
import 'package:eka_life_yoga/features/yoga_practice/pose/pose_landmark.dart';
import 'package:flutter/material.dart';

/// Symmetric standing skeleton in MediaPipe normalized space (anatomical L/R indices).
class CoordinateFixtures {
  static const canvas = Size(360, 504);
  static const buffer = Size(1280, 720);
  static const vis = 0.95;

  static List<PoseLandmark> symmetricBody() => [
        _lm(11, 0.35, 0.32),
        _lm(12, 0.65, 0.32),
        _lm(13, 0.30, 0.45),
        _lm(14, 0.70, 0.45),
        _lm(15, 0.28, 0.58),
        _lm(16, 0.72, 0.58),
        _lm(23, 0.40, 0.62),
        _lm(24, 0.60, 0.62),
        _lm(25, 0.38, 0.78),
        _lm(26, 0.62, 0.78),
        _lm(27, 0.37, 0.92),
        _lm(28, 0.63, 0.92),
      ];

  static PoseFrameMetadata metadata({
    required CameraLensDirection lens,
    int rotationDegrees = 0,
  }) =>
      PoseFrameMetadata(
        timestampMs: 1,
        bufferWidth: buffer.width.toInt(),
        bufferHeight: buffer.height.toInt(),
        rotationDegrees: rotationDegrees,
        lensDirection: lens,
      );

  static PoseLandmark _lm(int i, double x, double y) => PoseLandmark(
        index: i,
        x: x,
        y: y,
        z: 0,
        visibility: vis,
        presence: vis,
      );
}