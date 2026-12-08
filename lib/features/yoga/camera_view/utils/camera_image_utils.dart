import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

import '../../pose_detection/camera_pose_frame.dart';
import '../../pose_detection/pose_image_rotation.dart';

/// Build a [CameraPoseFrame] from a [CameraImage] for BlazePose.
CameraPoseFrame? cameraPoseFrameFromCameraImage({
  required CameraImage image,
  required CameraController controller,
  required CameraDescription camera,
  required Map<DeviceOrientation, int> orientationMap,
}) {
  final rotationDegrees = _rotationDegreesFromCamera(
    controller: controller,
    camera: camera,
    orientationMap: orientationMap,
  );
  if (rotationDegrees == null) return null;
  if (image.planes.isEmpty) return null;

  final rotation = PoseImageRotationDegrees.fromDegrees(rotationDegrees);
  final size = Size(image.width.toDouble(), image.height.toDouble());

  if (Platform.isIOS) {
    return CameraPoseFrame(
      size: size,
      rotation: rotation,
      planes: [
        {'bytes': image.planes.first.bytes},
      ],
      width: image.width,
      height: image.height,
      format: 'bgra8888',
      rotationDegrees: rotationDegrees,
    );
  }

  if (image.planes.length >= 3) {
    final y = image.planes[0];
    final u = image.planes[1];
    final v = image.planes[2];
    return CameraPoseFrame(
      size: size,
      rotation: rotation,
      planes: [
        {
          'bytes': y.bytes,
          'yRowStride': y.bytesPerRow,
          'yPixelStride': y.bytesPerPixel ?? 1,
        },
        {
          'bytes': u.bytes,
          'uRowStride': u.bytesPerRow,
          'uPixelStride': u.bytesPerPixel ?? 1,
        },
        {
          'bytes': v.bytes,
          'vRowStride': v.bytesPerRow,
          'vPixelStride': v.bytesPerPixel ?? 1,
        },
      ],
      width: image.width,
      height: image.height,
      format: 'yuv420',
      rotationDegrees: rotationDegrees,
    );
  }

  return CameraPoseFrame(
    size: size,
    rotation: rotation,
    planes: [
      {'bytes': image.planes.first.bytes},
    ],
    width: image.width,
    height: image.height,
    format: 'nv21',
    rotationDegrees: rotationDegrees,
  );
}

/// Drop oversized frames before heavy NV21 conversion (rear cam buffer spikes).
bool shouldSkipCameraImageForMl(CameraImage image) {
  if (!Platform.isAndroid) return false;
  return image.width * image.height > 1280 * 720;
}

int? _rotationDegreesFromCamera({
  required CameraController controller,
  required CameraDescription camera,
  required Map<DeviceOrientation, int> orientationMap,
}) {
  final sensorOrientation = camera.sensorOrientation;
  final rotationCompensation =
      orientationMap[controller.value.deviceOrientation];

  if (rotationCompensation == null) {
    return sensorOrientation;
  }

  if (camera.lensDirection == CameraLensDirection.front) {
    return (sensorOrientation + rotationCompensation) % 360;
  }
  return (sensorOrientation - rotationCompensation + 360) % 360;
}
