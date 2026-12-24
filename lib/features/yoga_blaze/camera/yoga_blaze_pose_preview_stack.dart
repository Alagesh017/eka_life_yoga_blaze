import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../yoga_practice/pose/pose_landmark.dart';
import '../coordinate/coordinate_debug_flags.dart';
import '../debug/coordinate_alignment_debug_painter.dart';
import '../pose/pose_landmark_painter.dart';
import '../settings/yoga_camera_preference.dart';

/// Camera + landmark dots in one [BoxFit.cover] stack.
///
/// - Many Android phones already show a selfie-mirrored front preview (like the
///   stock camera). Do **not** flip again — only mirror landmark X in the painter.
/// - Older CameraX builds show a non-mirrored preview; enable
///   [YogaCameraPreference.loadAndroidFrontPreviewNeedsSelfieFlip] to flip the
///   preview only (dots stay unmirrored in the painter; they share the frame).
class YogaBlazePosePreviewStack extends StatelessWidget {
  const YogaBlazePosePreviewStack({
    super.key,
    required this.previewKey,
    required this.controller,
    required this.landmarks,
    required this.imageAspect,
    required this.useFrontCamera,
    this.switching = false,
  });

  final GlobalKey previewKey;
  final CameraController controller;
  final ValueNotifier<List<PoseLandmark>> landmarks;
  final double imageAspect;
  final bool useFrontCamera;
  final bool switching;

  static Size previewContentSize(CameraValue value) {
    final ps = value.previewSize;
    if (ps != null && ps.width > 0 && ps.height > 0) {
      final landscape =
          value.deviceOrientation == DeviceOrientation.landscapeLeft ||
              value.deviceOrientation == DeviceOrientation.landscapeRight;
      return Size(
        landscape ? ps.width : ps.height,
        landscape ? ps.height : ps.width,
      );
    }
    final ar = value.aspectRatio;
    if (ar.isFinite && ar > 0) return Size(ar, 1);
    return const Size(3, 4);
  }

  @override
  Widget build(BuildContext context) {
    final flipPreviewOnly = useFrontCamera &&
        Platform.isAndroid &&
        YogaCameraPreference.loadAndroidFrontPreviewNeedsSelfieFlip();
    // Front camera: mirror dots when we are not flipping the preview texture.
    final mirrorDots = useFrontCamera && !flipPreviewOnly;

    return LayoutBuilder(
      builder: (context, constraints) {
        return ValueListenableBuilder<CameraValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final content = previewContentSize(value);
            final fitScale = content.width > 0 && content.height > 0
                ? math.max(
                    constraints.maxWidth / content.width,
                    constraints.maxHeight / content.height,
                  )
                : 1.0;

            Widget camera = RepaintBoundary(child: CameraPreview(controller));
            if (flipPreviewOnly) {
              camera = Transform(
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
                child: camera,
              );
            }

            final stack = Stack(
              key: previewKey,
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Colors.black),
                camera,
                IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: PoseLandmarkPainter(
                        landmarks: landmarks,
                        imageAspect: imageAspect,
                        mirror: mirrorDots,
                        previewFitScale: fitScale,
                        color: Colors.greenAccent,
                      ),
                      foregroundPainter: CoordinateDebugFlags.enabled
                          ? CoordinateAlignmentDebugPainter(
                              imageAspect: imageAspect,
                              mirror: mirrorDots,
                            )
                          : null,
                    ),
                  ),
                ),
              ],
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                ClipRect(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: content.width,
                      height: content.height,
                      child: stack,
                    ),
                  ),
                ),
                if (switching)
                  const ColoredBox(
                    color: Color(0x99000000),
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
