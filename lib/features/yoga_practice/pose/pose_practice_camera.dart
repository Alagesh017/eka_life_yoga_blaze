import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga_blaze/yoga/yoga_canvas_metrics.dart';
import '../../performance/services/camera_performance_settings.dart';
import '../../yoga/camera_view/utils/android_camera_tuning.dart';
import '../settings/pose_model_from_performance.dart';
import 'landmark_accuracy_bridge.dart';
import 'pose_landmark.dart';
import 'pose_landmarker_service.dart';
import 'pose_skeleton_painter.dart';

class PosePracticeCamera extends StatefulWidget {
  const PosePracticeCamera({
    super.key,
    required this.title,
    this.yogaCodeId,
    this.useFrontCamera = true,
    this.onLensToggled,
  });

  final String title;
  final int? yogaCodeId;
  final bool useFrontCamera;
  final void Function(bool isFront)? onLensToggled;

  @override
  State<PosePracticeCamera> createState() => _PosePracticeCameraState();
}

class _PosePracticeCameraState extends State<PosePracticeCamera>
    with WidgetsBindingObserver {
  final _poseService = PoseLandmarkerService();
  final _landmarks = ValueNotifier<List<PoseLandmark>>(const []);
  StreamSubscription<PoseLandmarkFrame>? _landmarksSub;

  CameraController? _controller;
  CameraDescription? _description;
  late bool _useFront = widget.useFrontCamera;
  bool _starting = false;
  bool _tearingDown = false;
  String? _error;
  late final PoseModelSelection _model = PoseModelSelection.current();
  int _frameCounter = 0;
  int _lastShownAccuracy = -1;
  int get _mediaPipeFrameStride => CameraPerformanceSettings.mlFrameStride;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    WakelockPlus.enable();
    Calculation.timer
      ..reset()
      ..start();
    _boot();
  }

  Future<void> _boot() async {
    if (_starting) return;
    _starting = true;
    setState(() => _error = null);
    try {
      if (!Platform.isAndroid && !Platform.isIOS) {
        setState(() => _error = 'Pose practice requires iOS or Android.');
        return;
      }
      if (!await _poseService.requestCameraPermission()) {
        setState(() => _error = 'Camera permission denied');
        return;
      }
      _landmarksSub ??=
          _poseService.landmarkFrames.listen(_onLandmarksFromNative);

      await _poseService.initialize(_model);
      await _poseService.start();

      final cams = await availableCameras();
      final lens =
          _useFront ? CameraLensDirection.front : CameraLensDirection.back;
      _description = cams.firstWhere(
        (c) => c.lensDirection == lens,
        orElse: () => cams.first,
      );

      await AndroidCameraTuning.ensureInitialized();
      final preset = AndroidCameraTuning.resolutionForLens(lens);

      final controller = CameraController(
        _description!,
        preset,
        enableAudio: false,
        imageFormatGroup: AndroidCameraTuning.imageFormatGroup,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.startImageStream(_onFrame);
      setState(() => _controller = controller);
    } on CameraException catch (e) {
      setState(() => _error = e.description ?? e.code);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      _starting = false;
    }
  }

  void _onLandmarksFromNative(PoseLandmarkFrame frame) {
    if (_tearingDown || !mounted) return;
    // Overlay first — do not wait for yoga eval.
    _landmarks.value = frame.landmarks;
    if (frame.landmarks.isEmpty) return;
    feedYogaAccuracy(
      landmarkFrame: frame,
      exerciseTitle: widget.title,
      yogaCodeId: widget.yogaCodeId,
    );
    final acc = Calculation.accuracy;
    if (acc != _lastShownAccuracy && mounted) {
      _lastShownAccuracy = acc;
      setState(() {});
    }
  }

  void _onFrame(CameraImage image) {
    if (_tearingDown) return;
    _frameCounter++;
    if (_frameCounter % _mediaPipeFrameStride != 0) return;

    final c = _controller;
    final d = _description;
    if (c == null || d == null) return;

    final dev = switch (c.value.deviceOrientation) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };
    final front = d.lensDirection == CameraLensDirection.front;
    final rotation = front
        ? (d.sensorOrientation + dev) % 360
        : (d.sensorOrientation - dev + 360) % 360;

    final isBgra = image.format.group == ImageFormatGroup.bgra8888;
    _poseService.processCameraFrame(
      image,
      rotation: rotation,
      isBgra: isBgra,
      lensDirection: d.lensDirection,
    );
  }

  Future<void> _toggleCamera() async {
    await _releaseCamera();
    _useFront = !_useFront;
    widget.onLensToggled?.call(_useFront);
    await _boot();
  }

  Future<void> _releaseCamera() async {
    final clearOverlay = !_tearingDown;
    final c = _controller;
    _controller = null;
    if (c != null) {
      try {
        if (c.value.isStreamingImages) await c.stopImageStream();
      } catch (_) {}
      await c.dispose();
    }
    if (!_tearingDown) {
      await _poseService.stop();
    }
    if (clearOverlay && !_tearingDown) {
      _landmarks.value = const [];
    }
    if (mounted && !_tearingDown) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _releaseCamera();
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      _boot();
    }
  }

  @override
  void dispose() {
    _tearingDown = true;
    WidgetsBinding.instance.removeObserver(this);
    _landmarksSub?.cancel();
    _landmarksSub = null;
    unawaited(_releaseCamera());
    unawaited(_poseService.dispose());
    WakelockPlus.disable();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _landmarks.dispose();
    super.dispose();
  }

  Widget _flipFront({required bool flip, required Widget child}) {
    if (!flip) return child;
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()..scale(-1.0, 1.0, 1.0),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.greenAccent),
      );
    }

    final flipFrontPreview = _useFront && Platform.isAndroid;
    final mirrorDots = _useFront && Platform.isAndroid && !flipFrontPreview;
    const imageAspect = 3 / 4;

    return LayoutBuilder(
      builder: (context, constraints) {
        YogaCanvasMetrics.update(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            ValueListenableBuilder<CameraValue>(
          valueListenable: controller,
          builder: (_, value, __) {
            final ps = value.previewSize;
            if (ps == null) return const ColoredBox(color: Colors.black);
            final landscape =
                value.deviceOrientation == DeviceOrientation.landscapeLeft ||
                    value.deviceOrientation == DeviceOrientation.landscapeRight;
            final pw = landscape ? ps.width : ps.height;
            final ph = landscape ? ps.height : ps.width;
            return ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: pw,
                  height: ph,
                  child: _flipFront(
                    flip: flipFrontPreview,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CameraPreview(controller),
                        IgnorePointer(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: PoseSkeletonPainter(
                                landmarks: _landmarks,
                                imageAspect: imageAspect,
                                mirror: mirrorDots,
                                color: Colors.greenAccent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  Text(
                    '${_model.shortLabel} · ${widget.title}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${Calculation.accuracy}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                    ),
                  ),
                  if (Calculation.res.isNotEmpty)
                    Text(
                      Calculation.res,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTimer(),
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 8,
          bottom: 24,
          child: SafeArea(
            child: IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
              onPressed: _starting ? null : _toggleCamera,
              icon: Icon(
                _useFront
                    ? Icons.camera_rear_outlined
                    : Icons.camera_front_outlined,
                color: Colors.white,
              ),
            ),
          ),
        ),
          ],
        );
      },
    );
  }

  String _formatTimer() {
    final t = Calculation.timer.elapsed;
    final m = t.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = t.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}