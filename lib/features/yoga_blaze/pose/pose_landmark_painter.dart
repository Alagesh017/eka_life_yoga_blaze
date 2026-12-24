import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../yoga_practice/pose/pose_landmark.dart';

/// Dots overlay — matches [BoxFit.cover] landmark mapping.
class PoseLandmarkPainter extends CustomPainter {
  PoseLandmarkPainter({
    required this.landmarks,
    required this.imageAspect,
    this.mirror = false,
    this.visibilityThreshold = 0.20,
    this.screenDotRadiusPx = 3.25,
    this.previewFitScale = 1.0,
    this.color = Colors.greenAccent,
  }) : super(repaint: landmarks);

  static const double defaultScreenDotRadiusPx = 3.25;

  final ValueListenable<List<PoseLandmark>> landmarks;
  final double imageAspect;
  final bool mirror;
  final double visibilityThreshold;
  final double screenDotRadiusPx;
  /// How much [FittedBox] scales preview content to the stage (child → screen).
  final double previewFitScale;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final list = landmarks.value;
    if (list.isEmpty || size.isEmpty) return;

    final coverScale = math.max(size.width / imageAspect, size.height);
    if (coverScale <= 0) return;

    final dw = imageAspect * coverScale;
    final dh = coverScale;
    final dx = (size.width - dw) / 2;
    final dy = (size.height - dh) / 2;

    final fit = previewFitScale > 0.01 ? previewFitScale : 1.0;
    final radiusInChild = screenDotRadiusPx / fit;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (final l in list) {
      final conf = math.max(l.visibility, l.presence);
      if (conf < visibilityThreshold) continue;
      final nx = mirror ? 1.0 - l.x : l.x;
      final p = Offset(dx + nx * dw, dy + l.y * dh);
      canvas.drawCircle(p, radiusInChild, fill);
    }
  }

  @override
  bool shouldRepaint(PoseLandmarkPainter oldDelegate) =>
      oldDelegate.landmarks != landmarks ||
      oldDelegate.imageAspect != imageAspect ||
      oldDelegate.mirror != mirror ||
      oldDelegate.visibilityThreshold != visibilityThreshold ||
      oldDelegate.screenDotRadiusPx != screenDotRadiusPx ||
      oldDelegate.previewFitScale != previewFitScale;
}