import 'dart:ui';

import '../../yoga/painter/pose_painter.dart';

/// Canvas size for ML Kit–style landmark translation (Blaze / practice screens).
abstract final class YogaCanvasMetrics {
  /// Preview overlay / painter layout.
  static Size canvasSize = PosePainter.lastCanvasSize;

  /// Angles + dart_eval — must match legacy full-screen mapping (not letterbox only).
  static Size accuracyCanvasSize = PosePainter.lastCanvasSize;

  static void update(Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    canvasSize = size;
    accuracyCanvasSize = size;
    PosePainter.lastCanvasSize = size;
  }

  /// Letterboxed preview in [previewStage]; accuracy still uses full [fullScreen].
  static void updateBlaze({
    required Size fullScreen,
    required Size previewStage,
  }) {
    if (fullScreen.width > 0 && fullScreen.height > 0) {
      accuracyCanvasSize = fullScreen;
      PosePainter.lastCanvasSize = fullScreen;
    }
    if (previewStage.width > 0 && previewStage.height > 0) {
      canvasSize = previewStage;
    }
  }
}