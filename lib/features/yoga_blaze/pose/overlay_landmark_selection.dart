/// BlazePose major joints for visual overlay only (indices 0–32 unchanged internally).
abstract final class OverlayLandmarkSelection {
  static const int leftShoulder = 11;
  static const int rightShoulder = 12;
  static const int leftElbow = 13;
  static const int rightElbow = 14;
  static const int leftWrist = 15;
  static const int rightWrist = 16;
  static const int leftHip = 23;
  static const int rightHip = 24;
  static const int leftKnee = 25;
  static const int rightKnee = 26;
  static const int leftAnkle = 27;
  static const int rightAnkle = 28;

  /// Twelve major anatomical landmarks shown on overlay.
  static const List<int> majorIndices = [
    leftShoulder,
    rightShoulder,
    leftElbow,
    rightElbow,
    leftWrist,
    rightWrist,
    leftHip,
    rightHip,
    leftKnee,
    rightKnee,
    leftAnkle,
    rightAnkle,
  ];

  static const Set<int> majorIndexSet = {
    leftShoulder,
    rightShoulder,
    leftElbow,
    rightElbow,
    leftWrist,
    rightWrist,
    leftHip,
    rightHip,
    leftKnee,
    rightKnee,
    leftAnkle,
    rightAnkle,
  };

  /// Hidden from overlay (face, fingers, heels, foot index, etc.).
  static const Set<int> hiddenOverlayIndices = {
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, // face
    17, 18, 19, 20, 21, 22, // hands
    29, 30, 31, 32, // heels / foot index
  };

  /// Skeleton segments between major joints only.
  static const List<(int, int)> majorConnections = [
    (leftShoulder, rightShoulder),
    (leftShoulder, leftElbow),
    (leftElbow, leftWrist),
    (rightShoulder, rightElbow),
    (rightElbow, rightWrist),
    (leftShoulder, leftHip),
    (rightShoulder, rightHip),
    (leftHip, rightHip),
    (leftHip, leftKnee),
    (leftKnee, leftAnkle),
    (rightHip, rightKnee),
    (rightKnee, rightAnkle),
  ];
}