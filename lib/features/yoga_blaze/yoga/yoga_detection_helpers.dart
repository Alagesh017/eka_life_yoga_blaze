import 'yoga_angle_input.dart';

bool yogaHasBody(YogaAngleInput i) {
  final angles = <int>[
    i.hipKneeAnkleLeft,
    i.hipKneeAnkleRight,
    i.shoulderHipKneeLeft,
    i.shoulderHipKneeRight,
    i.shoulderElbowWristLeft,
    i.shoulderElbowWristRight,
    i.shoulderElbowHipLeft,
    i.shoulderElbowHipRight,
    i.elbowShoulderHipLeft,
    i.elbowShoulderHipRight,
  ];
  final active = angles.where((a) => a > 25).length;
  return active >= 2;
}
