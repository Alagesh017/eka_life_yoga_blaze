import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Stable [CameraPreview] child — avoids rebuild-related black frames on Android CameraX.
class YogaBlazeCameraPreview extends StatefulWidget {
  const YogaBlazeCameraPreview({
    super.key,
    required this.controller,
    this.switching = false,
  });

  final CameraController controller;
  final bool switching;

  @override
  State<YogaBlazeCameraPreview> createState() => _YogaBlazeCameraPreviewState();
}

class _YogaBlazeCameraPreviewState extends State<YogaBlazeCameraPreview> {
  Widget? _surface;

  @override
  void initState() {
    super.initState();
    _bind(widget.controller);
  }

  @override
  void didUpdateWidget(YogaBlazeCameraPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _bind(widget.controller);
    }
  }

  void _bind(CameraController controller) {
    try {
      if (!controller.value.isInitialized) {
        _surface = null;
        return;
      }
    } on CameraException {
      _surface = null;
      return;
    }
    _surface = RepaintBoundary(child: CameraPreview(controller));
  }

  static Size _contentSize(CameraValue value) {
    final ps = value.previewSize;
    if (ps != null && ps.width > 0 && ps.height > 0) {
      final landscape = value.deviceOrientation == DeviceOrientation.landscapeLeft ||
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

  Widget _mirrorIfNeeded(CameraController c, Widget child) {
    if (!Platform.isAndroid) return child;
    if (c.description.lensDirection != CameraLensDirection.front) {
      return child;
    }
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final surface = _surface;
    if (surface == null) {
      return const ColoredBox(color: Colors.black);
    }

    return ValueListenableBuilder<CameraValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final size = _contentSize(value);
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: _mirrorIfNeeded(widget.controller, surface),
                ),
              ),
            ),
            if (widget.switching)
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
  }
}