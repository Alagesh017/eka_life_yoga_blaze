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
  return angles.where((a) => a > 0).length >= 3;
}