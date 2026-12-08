import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'pose_landmark.dart';

/// BlazePose-style connections for 33 landmarks.
const List<(int, int)> kPoseSkeletonConnections = [
  (0, 1),
  (1, 2),
  (2, 3),
  (3, 7),
  (0, 4),
  (4, 5),
  (5, 6),
  (6, 8),
  (9, 10),
  (11, 12),
  (11, 13),
  (13, 15),
  (15, 17),
  (15, 19),
  (15, 21),
  (17, 19),
  (12, 14),
  (14, 16),
  (16, 18),
  (16, 20),
  (16, 22),
  (18, 20),
  (11, 23),
  (12, 24),
  (23, 24),
  (23, 25),
  (24, 26),
  (25, 27),
  (26, 28),
  (27, 29),
  (28, 30),
  (27, 31),
  (28, 32),
];

class PoseSkeletonPainter extends CustomPainter {
  PoseSkeletonPainter({
    required this.landmarks,
    required this.imageAspect,
    this.mirror = false,
    this.visibilityThreshold = 0.45,
    this.dotRadius = 4.0,
    this.lineWidth = 2.5,
    this.color = Colors.greenAccent,
  }) : super(repaint: landmarks);

  final ValueListenable<List<PoseLandmark>> landmarks;
  final double imageAspect;
  final bool mirror;
  final double visibilityThreshold;
  final double dotRadius;
  final double lineWidth;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final list = landmarks.value;
    if (list.isEmpty || size.isEmpty) return;

    final scale = math.max(size.width / imageAspect, size.height);
    final dw = imageAspect * scale;
    final dh = scale;
    final dx = (size.width - dw) / 2;
    final dy = (size.height - dh) / 2;

    Offset? pointAt(int index) {
      if (index < 0 || index >= list.length) return null;
      final l = list[index];
      if (l.visibility < visibilityThreshold) return null;
      final nx = mirror ? 1.0 - l.x : l.x;
      return Offset(dx + nx * dw, dy + l.y * dh);
    }

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final (a, b) in kPoseSkeletonConnections) {
      final pa = pointAt(a);
      final pb = pointAt(b);
      if (pa == null || pb == null) continue;
      canvas.drawLine(pa, pb, linePaint);
    }

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final points = <Offset>[];
    for (var i = 0; i < list.length; i++) {
      final p = pointAt(i);
      if (p != null) points.add(p);
    }
    for (final p in points) {
      canvas.drawCircle(p, dotRadius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(PoseSkeletonPainter old) =>
      old.landmarks != landmarks ||
      old.imageAspect != imageAspect ||
      old.mirror != mirror;
}