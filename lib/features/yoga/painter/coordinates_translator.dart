import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';

import '../pose_detection/pose_image_rotation.dart';

double translateX(
  double x,
  Size canvasSize,
  Size imageSize,
  PoseImageRotation rotation,
  CameraLensDirection cameraLensDirection,
) {
  switch (rotation) {
    case PoseImageRotation.rotation90deg:
      return x *
          canvasSize.width /
          (Platform.isIOS ? imageSize.width : imageSize.height);
    case PoseImageRotation.rotation270deg:
      return canvasSize.width -
          x *
              canvasSize.width /
              (Platform.isIOS ? imageSize.width : imageSize.height);
    default:
      switch (cameraLensDirection) {
        case CameraLensDirection.back:
          return x * canvasSize.width / imageSize.width;
        default:
          return canvasSize.width - x * canvasSize.width / imageSize.width;
      }
  }
}

double translateY(
  double y,
  Size canvasSize,
  Size imageSize,
  PoseImageRotation rotation,
  CameraLensDirection cameraLensDirection,
) {
  switch (rotation) {
    case PoseImageRotation.rotation90deg:
    case PoseImageRotation.rotation270deg:
      return y *
          canvasSize.height /
          (Platform.isIOS ? imageSize.height : imageSize.width);
    default:
      return y * canvasSize.height / imageSize.height;
  }
}