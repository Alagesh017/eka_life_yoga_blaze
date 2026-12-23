import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../yoga/pose_detection/media_pipe_screen_axes.dart';
import '../../yoga_practice/pose/pose_inference_frame.dart';
import '../../yoga_practice/pose/pose_landmark.dart';
import 'pose_pipeline_debug.dart';

/// Joint angles and flags for backend `main(...)` — matches Educer-MainApp ML Kit
/// [Calculation.calculateAngle] / `processLandmarkData` semantics exactly.
class YogaAngleInput {
  const YogaAngleInput({
    required this.elbowShoulderHipLeft,
    required this.elbowShoulderHipRight,
    required this.shoulderElbowHipLeft,
    required this.shoulderElbowHipRight,
    required this.hipKneeAnkleLeft,
    required this.hipKneeAnkleRight,
    required this.shoulderHipElbowLeft,
    required this.shoulderHipElbowRight,
    required this.shoulderHipKneeLeft,
    required this.shoulderHipKneeRight,
    required this.elbowShoulderWristLeft,
    required this.elbowShoulderWristRight,
    required this.shoulderHipShoulder,
    required this.shoulderElbowWristLeft,
    required this.shoulderElbowWristRight,
    required this.angleBetweenHands,
    required this.angleBetweenLegs,
    required this.areBothHandsAboveNose,
    required this.isAnyHandAboveNose,
    required this.isAnyLegAboveNose,
  });

  final int elbowShoulderHipLeft;
  final int elbowShoulderHipRight;
  final int shoulderElbowHipLeft;
  final int shoulderElbowHipRight;
  final int hipKneeAnkleLeft;
  final int hipKneeAnkleRight;
  final int shoulderHipElbowLeft;
  final int shoulderHipElbowRight;
  final int shoulderHipKneeLeft;
  final int shoulderHipKneeRight;
  final int elbowShoulderWristLeft;
  final int elbowShoulderWristRight;
  final int shoulderHipShoulder;
  final int shoulderElbowWristLeft;
  final int shoulderElbowWristRight;
  final int angleBetweenHands;
  final int angleBetweenLegs;
  final bool areBothHandsAboveNose;
  final bool isAnyHandAboveNose;
  final bool isAnyLegAboveNose;

  static const empty = YogaAngleInput(
    elbowShoulderHipLeft: 0,
    elbowShoulderHipRight: 0,
    shoulderElbowHipLeft: 0,
    shoulderElbowHipRight: 0,
    hipKneeAnkleLeft: 0,
    hipKneeAnkleRight: 0,
    shoulderHipElbowLeft: 0,
    shoulderHipElbowRight: 0,
    shoulderHipKneeLeft: 0,
    shoulderHipKneeRight: 0,
    elbowShoulderWristLeft: 0,
    elbowShoulderWristRight: 0,
    shoulderHipShoulder: 0,
    shoulderElbowWristLeft: 0,
    shoulderElbowWristRight: 0,
    angleBetweenHands: 0,
    angleBetweenLegs: 0,
    areBothHandsAboveNose: false,
    isAnyHandAboveNose: false,
    isAnyLegAboveNose: false,
  );

  /// Same math as legacy [Calculation.processLandmarkData] on translated screen pixels.
  static YogaAngleInput fromScreenAxes(
    List<int> xAxisData,
    List<int> yAxisData,
  ) {
    if (xAxisData.length != 33 || yAxisData.length != 33) return empty;

    Offset p(int i) =>
        Offset(xAxisData[i].toDouble(), yAxisData[i].toDouble());

    return _fromOffsets(
      leftElbow: p(13),
      leftShoulder: p(11),
      leftHip: p(23),
      leftKnee: p(25),
      leftAnkle: p(27),
      leftWrist: p(15),
      rightShoulder: p(12),
      rightElbow: p(14),
      rightHip: p(24),
      rightKnee: p(26),
      rightAnkle: p(28),
      rightWrist: p(16),
      noseY: yAxisData[0].toDouble(),
      leftWristY: yAxisData[15].toDouble(),
      rightWristY: yAxisData[16].toDouble(),
      leftAnkleY: yAxisData[27].toDouble(),
      rightAnkleY: yAxisData[28].toDouble(),
    );
  }

  /// MediaPipe landmarks → oriented pixels → ML Kit [translateX]/[translateY] → angles.
  static YogaAngleInput fromMediaPipeWithMlKitMapping({
    required List<PoseLandmark> landmarks,
    required PoseFrameMetadata frame,
    required Size canvasSize,
    double visibilityThreshold = kMlKitConfidenceThreshold,
    int? yogaCodeId,
  }) {
    if (landmarks.isEmpty || canvasSize.width <= 0 || canvasSize.height <= 0) {
      return empty;
    }

    final xAxis = List<int>.filled(kPoseScreenAxisCount, 0);
    final yAxis = List<int>.filled(kPoseScreenAxisCount, 0);
    final oriented = frame.orientedPixelSize;

    fillMediaPipeScreenAxes(
      landmarks: landmarks,
      bufferImageSize: frame.bufferSize,
      orientedPixelSize: oriented,
      canvasSize: canvasSize,
      rotation: frame.rotation,
      cameraLensDirection: frame.lensDirection,
      xAxisData: xAxis,
      yAxisData: yAxis,
      visibilityThreshold: visibilityThreshold,
    );

    final input = fromScreenAxes(xAxis, yAxis);

    if (kDebugMode) {
      final imagePxX = List<double>.filled(kPoseScreenAxisCount, 0);
      final imagePxY = List<double>.filled(kPoseScreenAxisCount, 0);
      for (final lm in landmarks) {
        final i = lm.index;
        if (i < 0 || i >= kPoseScreenAxisCount) continue;
        if (mediaPipeLandmarkConfidence(lm) < visibilityThreshold) continue;
        imagePxX[i] = lm.x * oriented.width;
        imagePxY[i] = lm.y * oriented.height;
      }
      PosePipelineDebug.logFrame(
        landmarks: landmarks,
        xAxis: xAxis,
        yAxis: yAxis,
        imagePxX: imagePxX,
        imagePxY: imagePxY,
        angles: input,
        yogaCodeId: yogaCodeId,
      );
    }

    return input;
  }

  /// Normalized landmarks only (no canvas map). Prefer [fromMediaPipeWithMlKitMapping].
  static YogaAngleInput fromLandmarks(
    List<PoseLandmark> landmarks, {
    double visibilityThreshold = 0.65,
  }) {
    if (landmarks.isEmpty) return empty;

    PoseLandmark lm(int i) {
      for (final l in landmarks) {
        if (l.index == i) return l;
      }
      if (i < landmarks.length && landmarks[i].index == i) {
        return landmarks[i];
      }
      return const PoseLandmark(
        index: -1,
        x: 0,
        y: 0,
        z: 0,
        visibility: 0,
        presence: 0,
      );
    }

    Offset p(int i) {
      final l = lm(i);
      if (_confidence(l) < visibilityThreshold) return Offset.zero;
      return Offset(l.x, l.y);
    }

    final nose = lm(_BlazeLandmarkIndex.nose);
    final lw = lm(_BlazeLandmarkIndex.leftWrist);
    final rw = lm(_BlazeLandmarkIndex.rightWrist);
    final la = lm(_BlazeLandmarkIndex.leftAnkle);
    final ra = lm(_BlazeLandmarkIndex.rightAnkle);

    double yOrZero(PoseLandmark l) =>
        _confidence(l) >= visibilityThreshold ? l.y : 0.0;

    return _fromOffsets(
      leftElbow: p(_BlazeLandmarkIndex.leftElbow),
      leftShoulder: p(_BlazeLandmarkIndex.leftShoulder),
      leftHip: p(_BlazeLandmarkIndex.leftHip),
      leftKnee: p(_BlazeLandmarkIndex.leftKnee),
      leftAnkle: p(_BlazeLandmarkIndex.leftAnkle),
      leftWrist: p(_BlazeLandmarkIndex.leftWrist),
      rightShoulder: p(_BlazeLandmarkIndex.rightShoulder),
      rightElbow: p(_BlazeLandmarkIndex.rightElbow),
      rightHip: p(_BlazeLandmarkIndex.rightHip),
      rightKnee: p(_BlazeLandmarkIndex.rightKnee),
      rightAnkle: p(_BlazeLandmarkIndex.rightAnkle),
      rightWrist: p(_BlazeLandmarkIndex.rightWrist),
      noseY: yOrZero(nose),
      leftWristY: yOrZero(lw),
      rightWristY: yOrZero(rw),
      leftAnkleY: yOrZero(la),
      rightAnkleY: yOrZero(ra),
    );
  }

  static YogaAngleInput _fromOffsets({
    required Offset leftElbow,
    required Offset leftShoulder,
    required Offset leftHip,
    required Offset leftKnee,
    required Offset leftAnkle,
    required Offset leftWrist,
    required Offset rightShoulder,
    required Offset rightElbow,
    required Offset rightHip,
    required Offset rightKnee,
    required Offset rightAnkle,
    required Offset rightWrist,
    required double noseY,
    required double leftWristY,
    required double rightWristY,
    required double leftAnkleY,
    required double rightAnkleY,
  }) {
    final isLeftHandAboveNose = leftWristY < noseY;
    final isRightHandAboveNose = rightWristY < noseY;

    return YogaAngleInput(
      elbowShoulderHipLeft:
          _mlKitAngle(leftElbow, leftShoulder, leftHip),
      elbowShoulderHipRight:
          _mlKitAngle(rightElbow, rightShoulder, rightHip),
      shoulderElbowHipLeft:
          _mlKitAngle(leftShoulder, leftElbow, leftHip),
      shoulderElbowHipRight:
          _mlKitAngle(rightShoulder, rightElbow, rightHip),
      shoulderElbowWristLeft:
          _mlKitAngle(leftShoulder, leftElbow, leftWrist),
      shoulderElbowWristRight:
          _mlKitAngle(rightShoulder, rightElbow, rightWrist),
      hipKneeAnkleLeft: _mlKitAngle(leftHip, leftKnee, leftAnkle),
      hipKneeAnkleRight: _mlKitAngle(rightHip, rightKnee, rightAnkle),
      shoulderHipElbowLeft:
          _mlKitAngle(leftShoulder, leftHip, leftElbow),
      shoulderHipElbowRight:
          _mlKitAngle(rightShoulder, rightHip, rightElbow),
      shoulderHipKneeLeft:
          _mlKitAngle(leftShoulder, leftHip, leftKnee),
      shoulderHipKneeRight:
          _mlKitAngle(rightShoulder, rightHip, rightKnee),
      elbowShoulderWristLeft:
          _mlKitAngle(leftElbow, leftShoulder, leftWrist),
      elbowShoulderWristRight:
          _mlKitAngle(rightElbow, rightShoulder, rightWrist),
      shoulderHipShoulder:
          _mlKitAngle(leftShoulder, leftHip, rightShoulder),
      angleBetweenHands:
          _mlKitAngle(leftWrist, leftShoulder, rightWrist),
      angleBetweenLegs: _mlKitAngle(leftAnkle, leftHip, rightAnkle),
      areBothHandsAboveNose:
          isLeftHandAboveNose && isRightHandAboveNose,
      isAnyHandAboveNose:
          isLeftHandAboveNose || isRightHandAboveNose,
      isAnyLegAboveNose:
          leftAnkleY < noseY || rightAnkleY < noseY,
    );
  }
}

abstract final class _BlazeLandmarkIndex {
  static const nose = 0;
  static const leftShoulder = 11;
  static const rightShoulder = 12;
  static const leftElbow = 13;
  static const rightElbow = 14;
  static const leftWrist = 15;
  static const rightWrist = 16;
  static const leftHip = 23;
  static const rightHip = 24;
  static const leftKnee = 25;
  static const rightKnee = 26;
  static const leftAnkle = 27;
  static const rightAnkle = 28;
}

double _confidence(PoseLandmark l) => math.max(l.visibility, l.presence);

/// Unsigned angle at [b] between segments [a]–[b] and [c]–[b] (legacy ML Kit).
int _mlKitAngle(Offset a, Offset b, Offset c) {
  final radian = math.atan2(c.dy - b.dy, c.dx - b.dx) -
      math.atan2(a.dy - b.dy, a.dx - b.dx);
  var angle = (radian.abs() * 180.0) / math.pi;
  if (angle > 180.0) angle = 360.0 - angle;
  return angle.toInt();
}