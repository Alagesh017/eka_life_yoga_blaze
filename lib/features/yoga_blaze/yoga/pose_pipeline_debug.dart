import 'package:flutter/foundation.dart';

import '../../yoga_practice/pose/pose_landmark.dart' as mp;
import 'yoga_angle_input.dart';

/// Debug-only landmark / angle tracing for ML Kit parity checks.
abstract final class PosePipelineDebug {
  static const _traceIndices = <int>[
    0,
    11,
    12,
    13,
    14,
    15,
    16,
    23,
    24,
    25,
    26,
    27,
    28,
  ];

  static int _logEveryN = 30;
  static int _frameCounter = 0;

  static void logFrame({
    required List<mp.PoseLandmark> landmarks,
    required List<int> xAxis,
    required List<int> yAxis,
    required List<double> imagePxX,
    required List<double> imagePxY,
    required YogaAngleInput angles,
    int? yogaCodeId,
  }) {
    if (!kDebugMode) return;
    _frameCounter++;
    if (_frameCounter % _logEveryN != 0) return;

    final buf = StringBuffer(
      'PosePipelineDebug'
      '${yogaCodeId != null ? " yogaCodeId=$yogaCodeId" : ""} '
      'frame=$_frameCounter\n',
    );

    mp.PoseLandmark? lmAt(int i) {
      for (final l in landmarks) {
        if (l.index == i) return l;
      }
      return null;
    }

    for (final i in _traceIndices) {
      final lm = lmAt(i);
      if (lm == null) continue;
      buf.writeln(
        '  [$i] norm=(${lm.x.toStringAsFixed(3)},${lm.y.toStringAsFixed(3)}) '
        'imgPx=(${imagePxX[i].toStringAsFixed(1)},${imagePxY[i].toStringAsFixed(1)}) '
        'canvas=(${xAxis[i]},${yAxis[i]}) '
        'vis=${lm.visibility.toStringAsFixed(2)} pres=${lm.presence.toStringAsFixed(2)}',
      );
    }

    buf.writeln(
      '  angles hipKneeAnkle L/R=${angles.hipKneeAnkleLeft}/${angles.hipKneeAnkleRight} '
      'shoulderHipKnee L/R=${angles.shoulderHipKneeLeft}/${angles.shoulderHipKneeRight} '
      'shoulderElbowWrist L/R=${angles.shoulderElbowWristLeft}/${angles.shoulderElbowWristRight}',
    );
    buf.writeln(
      '  elbowShoulderHip L/R=${angles.elbowShoulderHipLeft}/${angles.elbowShoulderHipRight} '
      'hands=${angles.angleBetweenHands} legs=${angles.angleBetweenLegs}',
    );

    debugPrint(buf.toString());
  }
}
