import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../../yoga/camera_view/utils/android_camera_tuning.dart';
import '../../yoga/camera_view/utils/yoga_camera_session.dart';
import '../../yoga_practice/pose/pose_landmarker_service.dart';
import 'yoga_blaze_camera_bootstrap.dart';

class YogaBlazeCameraHandle {
  YogaBlazeCameraHandle({
    required this.controller,
    required this.description,
  });

  final CameraController controller;
  final CameraDescription description;
}

/// Serialized open/close — avoids CameraX black preview / camera-in-use races.
class YogaBlazeCameraOps {
  YogaBlazeCameraOps._();

  static Future<YogaBlazeCameraHandle?> open({
    required bool useFrontCamera,
    required void Function(CameraImage image) onFrame,
  }) {
    return YogaCameraSession.run(() async {
      await YogaBlazeCameraBootstrap.ensureInitialized();
      await AndroidCameraTuning.ensureInitialized();

      final cams = await YogaBlazeCameraBootstrap.cameras();
      if (cams.isEmpty) return null;

      final lens =
          useFrontCamera ? CameraLensDirection.front : CameraLensDirection.back;
      final description = cams.firstWhere(
        (c) => c.lensDirection == lens,
        orElse: () => cams.first,
      );

      final preset =
          AndroidCameraTuning.resolutionForLens(description.lensDirection);
      final format = AndroidCameraTuning.imageFormatGroup;

      final controller = CameraController(
        description,
        preset,
        enableAudio: false,
        imageFormatGroup: format,
      );

      await controller.initialize();
      await Future<void>.delayed(
        AndroidCameraTuning.afterInitializeBeforeImageStream,
      );

      if (description.lensDirection == CameraLensDirection.back) {
        await Future<void>.delayed(
          AndroidCameraTuning.extraDelayWhenOpeningRearLens,
        );
      }

      Object? streamError;
      for (var attempt = 0;
          attempt < AndroidCameraTuning.imageStreamRetryAttempts;
          attempt++) {
        try {
          await controller.startImageStream(onFrame);
          streamError = null;
          break;
        } catch (e) {
          streamError = e;
          if (kDebugMode) {
            debugPrint('startImageStream attempt ${attempt + 1}: $e');
          }
          try {
            if (controller.value.isStreamingImages) {
              await controller.stopImageStream();
            }
          } catch (_) {}
          await Future<void>.delayed(
            Duration(milliseconds: 180 * (attempt + 1)),
          );
        }
      }
      if (streamError != null) {
        await controller.dispose();
        throw CameraException('startImageStream', '$streamError');
      }

      if (!controller.value.isInitialized) {
        await controller.dispose();
        return null;
      }

      return YogaBlazeCameraHandle(
        controller: controller,
        description: description,
      );
    });
  }

  static Future<void> close(YogaBlazeCameraHandle? handle) {
    if (handle == null) return Future.value();
    return YogaCameraSession.run(() async {
      final c = handle.controller;
      try {
        if (c.value.isStreamingImages) {
          await c.stopImageStream();
        }
      } catch (e) {
        if (kDebugMode) debugPrint('stopImageStream: $e');
      }
      await Future<void>.delayed(AndroidCameraTuning.afterStopImageStreamDelay);
      try {
        await c.dispose();
      } catch (e) {
        if (kDebugMode) debugPrint('dispose camera: $e');
      }
      await Future<void>.delayed(AndroidCameraTuning.afterDisposeDelay);
    });
  }

  static ImageFormatGroup get previewFormat => Platform.isAndroid
      ? AndroidCameraTuning.imageFormatGroup
      : PoseLandmarkerService.preferredImageFormat;
}
