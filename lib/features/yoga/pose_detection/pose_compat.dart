/// BlazePose / MediaPipe landmark types (ML Kit–compatible surface for yoga UI).

enum PoseLandmarkType {
  nose,
  leftEyeInner,
  leftEye,
  leftEyeOuter,
  rightEyeInner,
  rightEye,
  rightEyeOuter,
  leftEar,
  rightEar,
  leftMouth,
  rightMouth,
  leftShoulder,
  rightShoulder,
  leftElbow,
  rightElbow,
  leftWrist,
  rightWrist,
  leftPinky,
  rightPinky,
  leftIndex,
  rightIndex,
  leftThumb,
  rightThumb,
  leftHip,
  rightHip,
  leftKnee,
  rightKnee,
  leftAnkle,
  rightAnkle,
  leftHeel,
  rightHeel,
  leftFootIndex,
  rightFootIndex,
}

extension PoseLandmarkTypeIndex on PoseLandmarkType {
  int get index => PoseLandmarkType.values.indexOf(this);
}

class PoseLandmark {
  final double x;
  final double y;
  final double z;
  final double likelihood;

  const PoseLandmark({
    required this.x,
    required this.y,
    this.z = 0,
    required this.likelihood,
  });
}

class Pose {
  final Map<PoseLandmarkType, PoseLandmark> landmarks;

  Pose({required this.landmarks});
}