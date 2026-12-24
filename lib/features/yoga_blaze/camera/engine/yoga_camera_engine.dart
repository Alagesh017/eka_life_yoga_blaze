import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../performance/services/camera_performance_settings.dart';
import '../../../yoga/camera_view/utils/android_camera_tuning.dart';
import '../../../yoga_practice/pose/pose_inference_frame.dart';
import '../../../yoga_practice/pose/pose_landmark.dart';
import '../../debug/landmark/landmark_stream_recorder.dart';
import '../../low_light/low_light_inference_config.dart';
import '../native/yuv_pipeline_config.dart';
import '../../../yoga_practice/pose/pose_landmarker_service.dart';
import '../../../yoga_practice/settings/pose_model_from_performance.dart';
import '../../accuracy/accuracy_evaluation_manager.dart';
import '../../monitoring/yoga_performance_monitor.dart';
import '../../settings/yoga_camera_preference.dart';
import '../../ui/yoga_blaze_camera_stage.dart';
import '../frame_pipeline/pose_frame_scheduler.dart';
import '../pose/landmark_processor.dart';
import '../yoga_blaze_camera_bootstrap.dart';
import '../yoga_blaze_camera_ops.dart';
import '../yoga_blaze_pose_preview_stack.dart';
import '../../pose/full_body_visibility_evaluator.dart';
import '../../pose/full_body_voice_guidance.dart';
import '../../yoga/pose_landmark_stabilizer.dart';
import '../../yoga/yoga_canvas_metrics.dart';
import '../../../yoga/voice/yoga_practice_voice.dart';

/// Production camera + pose pipeline (extracted from [YogaBlazePracticeScreen]).
class YogaCameraEngine extends StatefulWidget {
  const YogaCameraEngine({
    super.key,
    required this.previewKey,
    required this.title,
    required this.yogaCodeId,
    required this.onPoseEvaluated,
    required this.busyListenable,
    this.onPracticeReady,
    this.useFrontCamera,
    this.evaluationManager,
    this.framingVoice,
  });

  final GlobalKey previewKey;
  final String title;
  final int yogaCodeId;
  final VoidCallback onPoseEvaluated;
  final ValueNotifier<bool> busyListenable;
  final VoidCallback? onPracticeReady;
  final bool? useFrontCamera;
  final AccuracyEvaluationManager? evaluationManager;
  final YogaPracticeVoice? framingVoice;

  @override
  State<YogaCameraEngine> createState() => YogaCameraEngineState();
}

class YogaCameraEngineState extends State<YogaCameraEngine>
    with WidgetsBindingObserver {
  final _mpService = PoseLandmarkerService();
  final _landmarks = ValueNotifier<List<PoseLandmark>>(const []);
  final _fullBodyEvaluator = FullBodyVisibilityEvaluator();
  FullBodyVoiceGuidance? _framingVoiceGuidance;
  StreamSubscription<PoseLandmarkFrame>? _mpSub;
  YogaBlazeCameraHandle? _handle;
  late bool _useFrontCamera =
      widget.useFrontCamera ?? YogaCameraPreference.loadUseFrontCamera();
  int _bootGeneration = 0;
  bool _starting = false;
  bool _switchingCamera = false;
  bool _mpReady = false;
  bool _pipelineReady = false;
  bool _tearingDown = false;
  String? _error;
  bool _ingestFrames = true;
  bool _pausedForLifecycle = false;
  late final LandmarkProcessor _landmarkProcessor = LandmarkProcessor(
    PoseLandmarkStabilizer.forBlazePerformance(
        CameraPerformanceSettings.load()),
  );
  late final PoseFrameScheduler _frameScheduler =
      PoseFrameScheduler(_mpService);
  late final AccuracyEvaluationManager _evalManager =
      widget.evaluationManager ?? AccuracyEvaluationManager();
  int _evalGeneration = 0;
  double _previewAspect = 3 / 4;

  void toggleCamera() => _toggleCamera();

  /// Debug: apply [OverlayLandmarkConfig] without restarting camera.
  void reloadOverlayLandmarkMode() => _landmarkProcessor.reloadOverlayConfig();

  void _resetPoseOverlayState() {
    _landmarkProcessor.reset();
    _fullBodyEvaluator.reset();
    _framingVoiceGuidance?.reset();
    PoseInferenceFrameRegistry.clear();
  }

  @override
  void initState() {
    super.initState();
    // Hold native pose pipeline alive across pushReplacement to the next yoga.
    _mpService.retainPracticeSession();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_boot());
  }

  Future<void> _boot() async {
    _landmarkProcessor.reloadEvalConfig();
    _landmarkProcessor.reloadOverlayConfig();
    await _initPosePipeline();
    await _startCamera();
  }

  Future<void> _initPosePipeline() async {
    if (_mpReady || _tearingDown) return;
    try {
      if (!await _mpService.requestCameraPermission()) {
        if (mounted) setState(() => _error = 'Camera permission denied');
        return;
      }

      var selection = PoseModelSelection.current();
      try {
        await _mpService.initialize(selection);
      } on PlatformException {
        if (selection.useGpu) {
          selection = selection.withUseGpu(false);
          await _mpService.initialize(selection);
        } else {
          rethrow;
        }
      }

      await _mpService.ensureNativePipelineStarted(selection);
      await _syncLowLightInferenceConfig();
      await _syncYuvPipelineConfig();
      await _mpSub?.cancel();
      _mpSub = _mpService.landmarkFrames.listen(_onLandmarks);
      if (!mounted || _tearingDown) return;
      _mpReady = true;
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() => _error = e.message ?? 'Could not load BlazePose model');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Pose engine failed: $e');
      }
    }
  }

  void _onLandmarks(PoseLandmarkFrame frame) {
    if (_tearingDown || !mounted) return;
    YogaPerformanceMonitor.recordLandmarkEvent();
    _frameScheduler.onLandmarkDelivered();

    LandmarkStreamRecorder.instance.ingest(
      frame,
      metadata: PoseInferenceFrameRegistry.peekForRecording(
        frame.timestampMs,
      ),
    );
    if (kDebugMode && YogaPerformanceMonitor.enabled) {
      unawaited(_refreshLowLightStats());
    }

    final overlaySw = Stopwatch()..start();
    final processed = _landmarkProcessor.process(frame);
    overlaySw.stop();
    YogaPerformanceMonitor.evalLandmarkFilterMode =
        _landmarkProcessor.evalFilterMode.name;
    YogaPerformanceMonitor.overlayLandmarkMode =
        _landmarkProcessor.overlayMode.name;
    if (kDebugMode && YogaPerformanceMonitor.enabled) {
      YogaPerformanceMonitor.recordOverlayDelivery(
        frameTimestampMs: frame.timestampMs,
        overlayProcessMs: overlaySw.elapsedMilliseconds,
      );
    }
    final visibility = _fullBodyEvaluator.evaluate(
      processed.overlayLandmarks,
      frame.timestampMs,
    );
    if (widget.framingVoice != null) {
      _framingVoiceGuidance ??=
          FullBodyVoiceGuidance(widget.framingVoice!);
      unawaited(
        _framingVoiceGuidance!.onHint(
          instant: visibility.instant,
          hintKey: visibility.voiceHintKey,
          recoveryConfirmation: visibility.speakRecoveryConfirmation,
        ),
      );
    }

    _landmarks.value = visibility.showOverlay
        ? processed.overlayLandmarks
        : const [];

    final gen = _evalGeneration;
    unawaited(
      _evalManager
          .evaluate(
        landmarkFrame: processed.evalFrame(),
        exerciseTitle: widget.title,
        yogaCodeId: widget.yogaCodeId,
        evalGeneration: gen,
      )
          .then((_) {
        if (!mounted || _tearingDown) return;
        if (gen != _evalGeneration) return;
        widget.onPoseEvaluated();
      }),
    );
  }

  Future<void> _startCamera() async {
    if (_starting) return;
    final generation = ++_bootGeneration;
    _starting = true;
    widget.busyListenable.value = true;
    if (mounted) {
      setState(() {
        _pipelineReady = false;
        _error = null;
      });
    }
    try {
      if (!_mpReady) {
        await _initPosePipeline();
        if (!_mpReady) return;
      }
      await YogaBlazeCameraBootstrap.ensureInitialized();
      await AndroidCameraTuning.ensureInitialized();
      if (generation != _bootGeneration || !mounted) return;

      await Future<void>.delayed(AndroidCameraTuning.beforeNewControllerDelay);

      final opened = await YogaBlazeCameraOps.open(
        useFrontCamera: _useFrontCamera,
        onFrame: _onFrame,
      );
      if (generation != _bootGeneration || !mounted) {
        await YogaBlazeCameraOps.close(opened);
        return;
      }
      if (opened == null) {
        setState(() => _error = 'No camera available');
        return;
      }
      _ingestFrames = true;
      _resetPoseOverlayState();
      _frameScheduler.reset();
      YogaPerformanceMonitor.reset();
      _evalGeneration = _evalManager.sessionGeneration;
      _previewAspect = _previewContentAspect(opened.controller);
      setState(() {
        _handle = opened;
        _pipelineReady = true;
        _switchingCamera = false;
      });
      _fullBodyEvaluator.setActivePractice(true);
      widget.onPracticeReady?.call();
      widget.busyListenable.value = false;
    } on CameraException catch (e) {
      if (mounted && generation == _bootGeneration) {
        setState(() => _error = e.description ?? e.code);
      }
    } catch (e) {
      if (mounted && generation == _bootGeneration) {
        setState(() => _error = '$e');
      }
    } finally {
      _starting = false;
      widget.busyListenable.value =
          _handle == null || !_pipelineReady || _switchingCamera;
    }
  }

  void _onFrame(CameraImage image) {
    if (_tearingDown || !_ingestFrames) return;
    final h = _handle;
    if (h == null || !_pipelineReady || !_mpReady) return;
    final c = h.controller;
    final d = h.description;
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
    _frameScheduler.onCameraImage(
      image,
      rotation: rotation,
      isBgra: isBgra,
      lensDirection: d.lensDirection,
    );
  }

  Future<void> _stopCamera() async {
    _bootGeneration++;
    final h = _handle;
    _handle = null;
    _ingestFrames = false;
    widget.busyListenable.value = true;
    await YogaBlazeCameraOps.close(h);
    if (mounted && !_tearingDown) {
      setState(() => _pipelineReady = false);
    }
  }

  double _previewContentAspect(CameraController controller) {
    final ps = controller.value.previewSize;
    if (ps != null && ps.width > 0 && ps.height > 0) {
      final landscape = controller.value.deviceOrientation ==
              DeviceOrientation.landscapeLeft ||
          controller.value.deviceOrientation ==
              DeviceOrientation.landscapeRight;
      final w = landscape ? ps.width : ps.height;
      final h = landscape ? ps.height : ps.width;
      if (h > 0) return w / h;
    }
    final ar = controller.value.aspectRatio;
    if (ar.isFinite && ar > 0) return ar;
    return 3 / 4;
  }

  Future<void> _toggleCamera() async {
    if (_switchingCamera || _starting) return;
    setState(() => _switchingCamera = true);
    widget.busyListenable.value = true;
    _evalManager.bumpSessionGeneration();
    _evalGeneration = _evalManager.sessionGeneration;
    await _stopCamera();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _useFrontCamera = !_useFrontCamera;
    await YogaCameraPreference.saveUseFrontCamera(_useFrontCamera);
    _resetPoseOverlayState();
    _frameScheduler.reset();
    await _mpService.resetLowLightAdaptiveState();
    await _mpService.resetYuvConversionBuffers();
    await _startCamera();
  }

  Future<void> _syncYuvPipelineConfig() async {
    final mode = YuvPipelineConfig.load();
    await _mpService.applyYuvPipelineMode(YuvPipelineConfig.nativeModeName(mode));
  }

  Future<void> _syncLowLightInferenceConfig() async {
    final cfg = LowLightInferenceConfig.load();
    YogaPerformanceMonitor.lowLightInferenceMode = cfg.mode.name;
    await _mpService.applyLowLightInferenceConfig(cfg.toNativeMap());
  }

  Future<void> _refreshLowLightStats() async {
    final stats = await _mpService.readLowLightFrameStats();
    if (stats == null) return;
    final luma = (stats['meanLuma'] as num?)?.toDouble();
    final ms = (stats['preprocessMs'] as num?)?.toInt();
    final mode = stats['appliedMode'] as String?;
    if (luma != null) {
      YogaPerformanceMonitor.lastInferenceMeanLuma = luma;
      LandmarkStreamRecorder.instance.setLastInferenceMeanLuma(luma);
    }
    if (ms != null) YogaPerformanceMonitor.recordInferencePreprocessMs(ms);
    if (mode != null) YogaPerformanceMonitor.lowLightInferenceMode = mode;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_tearingDown) return;
    switch (state) {
      case AppLifecycleState.inactive:
        _ingestFrames = false;
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (_pausedForLifecycle) return;
        _pausedForLifecycle = true;
        _ingestFrames = false;
        if (AndroidCameraTuning.stopCameraOnBackground) {
          unawaited(_stopCamera());
        }
        break;
      case AppLifecycleState.resumed:
        _pausedForLifecycle = false;
        if (_handle == null || !_pipelineReady) {
          if (!_starting) unawaited(_startCamera());
        } else {
          _ingestFrames = true;
        }
        break;
      case AppLifecycleState.detached:
        unawaited(_stopCamera());
        break;
    }
  }

  @override
  void dispose() {
    _tearingDown = true;
    _bootGeneration++;
    _ingestFrames = false;
    _mpReady = false;
    _evalManager.bumpSessionGeneration();
    WidgetsBinding.instance.removeObserver(this);
    _mpSub?.cancel();
    _mpSub = null;
    unawaited(_stopCamera());
    unawaited(_mpService.releasePracticeSession());
    _resetPoseOverlayState();
    _frameScheduler.reset();
    _landmarks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return ColoredBox(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _starting
                      ? null
                      : () {
                          YogaBlazeCameraBootstrap.invalidateCache();
                          setState(() => _error = null);
                          unawaited(_startCamera());
                        },
                  child: const Text('Retry camera'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final handle = _handle;
    final loading = handle == null || !_pipelineReady || _switchingCamera;
    final imageAspect = _previewAspect;

    return RepaintBoundary(
      child: ColoredBox(
        color: Colors.black,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fullScreen = Size(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            final frame = YogaBlazeCameraStage.frameSize(fullScreen);
            YogaCanvasMetrics.updateBlaze(
              fullScreen: fullScreen,
              previewStage: frame,
            );

            if (loading) {
              return const YogaBlazeCameraStage(
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              );
            }

            return YogaBlazeCameraStage(
              child: YogaBlazePosePreviewStack(
                key: ValueKey(handle.controller.hashCode),
                previewKey: widget.previewKey,
                controller: handle.controller,
                landmarks: _landmarks,
                imageAspect: imageAspect,
                useFrontCamera: _useFrontCamera,
                switching: _switchingCamera,
              ),
            );
          },
        ),
      ),
    );
  }
}
