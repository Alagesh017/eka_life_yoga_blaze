import '../../yoga/pose_detection/media_pipe_screen_axes.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga_practice/pose/pose_inference_frame.dart';
import '../../yoga_practice/pose/pose_landmark.dart';
import 'yoga_canvas_metrics.dart';

/// Updates [Calculation.lastRightWristX]/[Y] for wrist-on-balloon (legacy camera).
void syncCalculationWristScreenCoords({
  required List<PoseLandmark> landmarks,
  required PoseFrameMetadata frame,
}) {
  final canvas = YogaCanvasMetrics.canvasSize;
  if (canvas.width <= 0 || canvas.height <= 0) return;

  final xAxis = List<int>.filled(kPoseScreenAxisCount, 0);
  final yAxis = List<int>.filled(kPoseScreenAxisCount, 0);
  fillMediaPipeScreenAxes(
    landmarks: landmarks,
    bufferImageSize: frame.bufferSize,
    orientedPixelSize: frame.orientedPixelSize,
    canvasSize: canvas,
    rotation: frame.rotation,
    cameraLensDirection: frame.lensDirection,
    xAxisData: xAxis,
    yAxisData: yAxis,
  );

  Calculation.lastLeftWristX = xAxis[15];
  Calculation.lastLeftWristY = yAxis[15];
  Calculation.lastRightWristX = xAxis[16];
  Calculation.lastRightWristY = yAxis[16];
}
