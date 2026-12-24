import 'package:flutter/material.dart';

import '../coordinate/pose_overlay_coordinate_mapper.dart';

/// Debug grid on the preview stack (normalized 0.25/0.5/0.75 lines).
class CoordinateAlignmentDebugPainter extends CustomPainter {
  CoordinateAlignmentDebugPainter({
    required this.imageAspect,
    this.mirror = false,
  });

  final double imageAspect;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final grid = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1;

    for (final t in const [0.25, 0.5, 0.75]) {
      final top = PoseOverlayCoordinateMapper.normalizedToCanvas(
        normalizedX: 0.5,
        normalizedY: t,
        canvasSize: size,
        imageAspect: imageAspect,
        mirrorHorizontal: mirror,
      );
      final left = PoseOverlayCoordinateMapper.normalizedToCanvas(
        normalizedX: t,
        normalizedY: 0.5,
        canvasSize: size,
        imageAspect: imageAspect,
        mirrorHorizontal: mirror,
      );
      final layout = PoseOverlayCoordinateMapper.coverLayout(
        canvasSize: size,
        imageAspect: imageAspect,
      );
      canvas.drawLine(
        Offset(layout.dx, top.dy),
        Offset(layout.dx + layout.dw, top.dy),
        grid,
      );
      canvas.drawLine(
        Offset(left.dx, layout.dy),
        Offset(left.dx, layout.dy + layout.dh),
        grid,
      );
    }

    final border = Paint()
      ..color = const Color(0xAA00C9E0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final layout = PoseOverlayCoordinateMapper.coverLayout(
      canvasSize: size,
      imageAspect: imageAspect,
    );
    canvas.drawRect(
      Rect.fromLTWH(layout.dx, layout.dy, layout.dw, layout.dh),
      border,
    );
  }

  @override
  bool shouldRepaint(CoordinateAlignmentDebugPainter oldDelegate) =>
      oldDelegate.imageAspect != imageAspect || oldDelegate.mirror != mirror;
}