import 'package:flutter/material.dart';
import 'package:eka_life_yoga/features/yoga/yoga_calculation/calculation.dart';

/// Wrist-on-balloon advance — same rule as legacy [camera_view] `_startWristCheck`.
class YogaWristBalloonAdvance {
  YogaWristBalloonAdvance._();

  static const double hitRadiusPx = 70;

  static bool shouldTriggerAdvance({
    required GlobalKey previewKey,
    required GlobalKey balloonKey,
  }) {
    final balloonCenter = _balloonGlobalCenter(balloonKey);
    if (balloonCenter == null) return false;

    final rw = _wristGlobal(
      Calculation.lastRightWristX,
      Calculation.lastRightWristY,
      previewKey,
    );
    final lw = _wristGlobal(
      Calculation.lastLeftWristX,
      Calculation.lastLeftWristY,
      previewKey,
    );
    final hasRight = rw.dx != 0 || rw.dy != 0;
    final hasLeft = lw.dx != 0 || lw.dy != 0;
    if (!hasRight && !hasLeft) return false;

    final distR = hasRight ? (balloonCenter - rw).distance : double.infinity;
    final distL = hasLeft ? (balloonCenter - lw).distance : double.infinity;
    return distR < hitRadiusPx || distL < hitRadiusPx;
  }

  /// Landmark screen axes are preview-stage local (legacy [PosePainter] canvas).
  static Offset _wristGlobal(int x, int y, GlobalKey previewKey) {
    if (x == 0 && y == 0) return Offset.zero;
    final local = Offset(x.toDouble(), y.toDouble());
    final preview =
        previewKey.currentContext?.findRenderObject() as RenderBox?;
    if (preview == null || !preview.hasSize) return local;
    return preview.localToGlobal(local);
  }

  static Offset? _balloonGlobalCenter(GlobalKey balloonKey) {
    final box =
        balloonKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final pos = box.localToGlobal(Offset.zero);
    return Offset(
      pos.dx + box.size.width / 2,
      pos.dy + box.size.height / 2,
    );
  }
}