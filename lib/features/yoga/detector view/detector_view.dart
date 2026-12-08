// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:camera/camera.dart';

import '../camera_view/views/camera_view.dart';
import '../pose_detection/camera_pose_frame.dart';
import '../yoga_sequence/yoga_sequence_config.dart';

enum DetectorViewMode { liveFeed, gallery }

class DetectorView extends StatelessWidget {
  const DetectorView({
    super.key,
    required this.exercise_title,
    required this.title,
    required this.exercise_imgPath,
    required this.onImage,
    required this.allYogaNames,
    this.customPaint,
    this.poseOverlayNotifier,
    this.text,
    this.onCameraFeedReady,
    this.onDetectorViewModeChanged,
    this.onCameraLensDirectionChanged,
    this.onHighKneeModeChanged,
    this.onChakarasanaModeChanged,
    required List<Text> additionalWidgets,
    required this.initialCameraLensDirection,
    required this.exercise_metValue,
    this.routineId,
    this.yogaId,
    this.categoryId,
    this.sets,
    this.seconds,
    this.initialYogaIndex = 0,
    this.sequenceConfig = const YogaSequenceConfig(isSequence: false),
    this.yogaNameNotifier,
    this.yogaCodeIdNotifier,
    this.yogaImgPathNotifier,
    this.poseInferenceStride,
  });
  final List<String> allYogaNames;
  final String exercise_title;
  final String title;
  final String exercise_imgPath;
  final double exercise_metValue;
  final CustomPaint? customPaint;
  final ValueNotifier<CustomPaint?>? poseOverlayNotifier;
  final String? text;
  final FutureOr<void> Function(CameraPoseFrame frame) onImage;
  final Function()? onCameraFeedReady;
  final Function(DetectorViewMode mode)? onDetectorViewModeChanged;
  final Function(CameraLensDirection direction)? onCameraLensDirectionChanged;
  final Function()? onHighKneeModeChanged;
  final Function()? onChakarasanaModeChanged;
  final CameraLensDirection initialCameraLensDirection;

  // Routine progress tracking parameters
  final int? routineId;
  final int? yogaId;
  final int? categoryId;

  // Yoga configuration from home screen
  final int? sets;
  final int? seconds;
  final int initialYogaIndex;
  final YogaSequenceConfig sequenceConfig;
  final ValueNotifier<String>? yogaNameNotifier;
  final ValueNotifier<int?>? yogaCodeIdNotifier;
  final ValueNotifier<String>? yogaImgPathNotifier;
  final int? poseInferenceStride;

  @override
  Widget build(BuildContext context) {
    // Initialize the controller
    final DetectorController controller = Get.put(DetectorController());

    return Scaffold(
      body: Obx(() {
        if (controller.mode.value == DetectorViewMode.liveFeed) {
          return CameraView(
            key: const ValueKey('educer-yoga-camera-view'),
            exercise_title: exercise_title,
            exercise_imgPath: exercise_imgPath,
            exercise_metValue: exercise_metValue,
            customPaint: customPaint,
            poseOverlayNotifier: poseOverlayNotifier,
            onImage: onImage,
            onCameraFeedReady: onCameraFeedReady,
            initialCameraLensDirection: initialCameraLensDirection,
            onCameraLensDirectionChanged: onCameraLensDirectionChanged,
            allYogaNames: allYogaNames,
            routineId: routineId,
            yogaId: yogaId,
            categoryId: categoryId,
            sets: sets,
            seconds: seconds,
            initialYogaIndex: initialYogaIndex,
            sequenceConfig: sequenceConfig,
            yogaNameNotifier: yogaNameNotifier,
            yogaCodeIdNotifier: yogaCodeIdNotifier,
            yogaImgPathNotifier: yogaImgPathNotifier,
            poseInferenceStride: poseInferenceStride,
          );
        } else if (controller.mode.value == DetectorViewMode.gallery) {
          return const Text("Gallery View");
        } else {
          return Container(); // Fallback for unrecognized mode
        }
      }),
    );
  }
}

class DetectorController extends GetxController {
  // Observable variables
  var mode = DetectorViewMode.liveFeed.obs;
  var cameraLensDirection = CameraLensDirection.front.obs;

  // Methods to update state
  void setMode(DetectorViewMode newMode) {
    mode.value = newMode;
  }

  void setCameraLensDirection(CameraLensDirection direction) {
    cameraLensDirection.value = direction;
  }
}
