import 'dart:math' as math;
import 'dart:ui';

/// Maps MediaPipe normalized landmarks onto the Blaze [BoxFit.cover] preview stack.
///
/// Separate from [fillMediaPipeScreenAxes] / [translateX] used for yoga angles
/// ([YogaCanvasMetrics.accuracyCanvasSize]).
class PoseOverlayCoordinateMapper {
  const PoseOverlayCoordinateMapper._();

  static ({double dw, double dh, double dx, double dy, double coverScale})
      coverLayout({
    required Size canvasSize,
    required double imageAspect,
  }) {
    final coverScale = math.max(
      canvasSize.width / imageAspect,
      canvasSize.height,
    );
    final dw = imageAspect * coverScale;
    final dh = coverScale;
    final dx = (canvasSize.width - dw) / 2;
    final dy = (canvasSize.height - dh) / 2;
    return (dw: dw, dh: dh, dx: dx, dy: dy, coverScale: coverScale);
  }

  static Offset normalizedToCanvas({
    required double normalizedX,
    required double normalizedY,
    required Size canvasSize,
    required double imageAspect,
    bool mirrorHorizontal = false,
  }) {
    final nx = mirrorHorizontal ? 1.0 - normalizedX : normalizedX;
    final layout = coverLayout(
      canvasSize: canvasSize,
      imageAspect: imageAspect,
    );
    return Offset(
      layout.dx + nx * layout.dw,
      layout.dy + normalizedY * layout.dh,
    );
  }
}