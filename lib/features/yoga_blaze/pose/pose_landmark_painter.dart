import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../yoga_practice/pose/pose_landmark.dart';
import '../coordinate/pose_overlay_coordinate_mapper.dart';
import 'overlay_landmark_selection.dart';

/// Major-joint dots + skeleton — [BoxFit.cover] mapping.
class PoseLandmarkPainter extends CustomPainter {
  PoseLandmarkPainter({
    required this.landmarks,
    required this.imageAspect,
    this.mirror = false,
    this.visibilityThreshold = 0.20,
    this.screenDotRadiusPx = 3.25,
    this.previewFitScale = 1.0,
    this.color = Colors.greenAccent,
    this.lineWidth = 2.0,
  }) : super(repaint: landmarks);

  static const double defaultScreenDotRadiusPx = 3.25;

  final ValueListenable<List<PoseLandmark>> landmarks;
  final double imageAspect;
  final bool mirror;
  final double visibilityThreshold;
  final double screenDotRadiusPx;
  final double lineWidth;

  /// How much [FittedBox] scales preview content to the stage (child → screen).
  final double previewFitScale;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final list = landmarks.value;
    if (list.isEmpty || size.isEmpty) return;

    final layout = PoseOverlayCoordinateMapper.coverLayout(
      canvasSize: size,
      imageAspect: imageAspect,
    );
    if (layout.coverScale <= 0) return;

    final fit = previewFitScale > 0.01 ? previewFitScale : 1.0;
    final radiusInChild = screenDotRadiusPx / fit;
    final strokeInChild = lineWidth / fit;

    Offset? pointAt(int index) {
      if (index < 0 || index >= list.length) return null;
      final l = list[index];
      final conf = math.max(l.visibility, l.presence);
      if (conf < visibilityThreshold) return null;
      return PoseOverlayCoordinateMapper.normalizedToCanvas(
        normalizedX: l.x,
        normalizedY: l.y,
        canvasSize: size,
        imageAspect: imageAspect,
        mirrorHorizontal: mirror,
      );
    }

    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = strokeInChild
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final (a, b) in OverlayLandmarkSelection.majorConnections) {
      final pa = pointAt(a);
      final pb = pointAt(b);
      if (pa == null || pb == null) continue;
      canvas.drawLine(pa, pb, linePaint);
    }

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (final idx in OverlayLandmarkSelection.majorIndices) {
      final p = pointAt(idx);
      if (p == null) continue;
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
      oldDelegate.previewFitScale != previewFitScale ||
      oldDelegate.lineWidth != lineWidth;
}