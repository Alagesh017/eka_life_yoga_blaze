/// Image rotation for camera frames (replaces ML Kit [InputImageRotation]).
enum PoseImageRotation {
  rotation0deg,
  rotation90deg,
  rotation180deg,
  rotation270deg,
}

extension PoseImageRotationDegrees on PoseImageRotation {
  int get degrees {
    switch (this) {
      case PoseImageRotation.rotation0deg:
        return 0;
      case PoseImageRotation.rotation90deg:
        return 90;
      case PoseImageRotation.rotation180deg:
        return 180;
      case PoseImageRotation.rotation270deg:
        return 270;
    }
  }

  static PoseImageRotation fromDegrees(int degrees) {
    switch (degrees % 360) {
      case 90:
        return PoseImageRotation.rotation90deg;
      case 180:
        return PoseImageRotation.rotation180deg;
      case 270:
        return PoseImageRotation.rotation270deg;
      default:
        return PoseImageRotation.rotation0deg;
    }
  }
}