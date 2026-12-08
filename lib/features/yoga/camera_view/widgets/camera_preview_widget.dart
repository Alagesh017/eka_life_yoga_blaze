import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../../../styles/themes/app_colors.dart';

/// Front camera on Android (CameraX) often shows a non-mirror preview; flip so
/// the UI matches natural selfie view and the pose overlay.
Widget _mirrorFrontPreviewIfNeeded(CameraController controller, Widget child) {
  if (!Platform.isAndroid) return child;
  if (controller.description.lensDirection != CameraLensDirection.front) {
    return child;
  }
  return Transform(
    alignment: Alignment.center,
    transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
    child: child,
  );
}

/// Full-width camera frame (70% screen height), letterboxed on black.
class CameraAspectFrame extends StatelessWidget {
  static const double heightFraction = 0.7;

  final Widget child;

  const CameraAspectFrame({
    super.key,
    required this.child,
  });

  static Size frameSize(Size screen) {
    if (screen.width <= 0 || screen.height <= 0) return Size.zero;
    return Size(screen.width, screen.height * heightFraction);
  }

  @override
  Widget build(BuildContext context) {
    final size = frameSize(MediaQuery.sizeOf(context));
    if (size == Size.zero) return const SizedBox.shrink();

    return Center(
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: child,
      ),
    );
  }
}

Size _cameraPreviewContentSize(CameraController controller) {
  final previewSize = controller.value.previewSize;
  if (previewSize != null &&
      previewSize.width > 0 &&
      previewSize.height > 0) {
    return Size(previewSize.height, previewSize.width);
  }

  final aspect = controller.value.aspectRatio;
  if (aspect.isFinite && aspect > 0) {
    return Size(aspect, 1);
  }
  return const Size(9, 16);
}

/// Keeps the native [CameraPreview] subtree stable across parent [setState]
/// calls — rebuilding the preview every frame causes Android preview freeze/black.
class CameraPreviewWidget extends StatefulWidget {
  final CameraController? controller;
  final bool changingCameraLens;
  final AnimationController cameraSwitchAnimController;
  const CameraPreviewWidget({
    super.key,
    required this.controller,
    required this.changingCameraLens,
    required this.cameraSwitchAnimController,
  });

  @override
  State<CameraPreviewWidget> createState() => _CameraPreviewWidgetState();
}

class _CameraPreviewWidgetState extends State<CameraPreviewWidget> {
  Widget? _previewSurface;

  @override
  void initState() {
    super.initState();
    _rebindPreview(widget.controller);
  }

  @override
  void didUpdateWidget(CameraPreviewWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _rebindPreview(widget.controller);
    }
  }

  void _rebindPreview(CameraController? controller) {
    if (controller == null) {
      _previewSurface = null;
      return;
    }
    try {
      if (!controller.value.isInitialized) {
        _previewSurface = null;
        return;
      }
    } on CameraException {
      _previewSurface = null;
      return;
    }
    _previewSurface = RepaintBoundary(
      child: CameraPreview(controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewSurface;
    final controller = widget.controller;
    if (preview == null || controller == null) return const SizedBox.shrink();

    final contentSize = _cameraPreviewContentSize(controller);

    return CameraAspectFrame(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: FittedBox(
              fit: BoxFit.cover,
              alignment: Alignment.center,
              child: SizedBox(
                width: contentSize.width,
                height: contentSize.height,
                child: _mirrorFrontPreviewIfNeeded(controller, preview),
              ),
            ),
          ),
          if (widget.changingCameraLens)
            ColoredBox(
              color: AppColors.black.withValues(alpha: 0.45),
              child: Center(
                child: RotationTransition(
                  turns: widget.cameraSwitchAnimController,
                  child: Icon(
                    Icons.cameraswitch_rounded,
                    size: 80,
                    color: AppColors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
