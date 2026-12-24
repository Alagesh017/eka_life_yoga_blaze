import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_config.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import '../../yoga_practice/pose/pose_landmark.dart';
import '../../yoga_practice/pose/pose_landmarker_service.dart';
import '../../yoga_practice/settings/pose_model_from_performance.dart';
import '../../performance/services/camera_performance_settings.dart';
import '../camera/yoga_blaze_camera_bootstrap.dart';
import '../camera/yoga_blaze_camera_ops.dart';
import '../camera/yoga_blaze_pose_preview_stack.dart';
import '../yoga/pose_landmark_stabilizer.dart';
import '../session/yoga_blaze_activity_logger.dart';
import '../session/yoga_blaze_routine_progress.dart';
import '../session/yoga_blaze_session_advance.dart';
import '../../yoga/camera_view/utils/android_camera_tuning.dart';
import '../settings/screen_wake.dart';
import '../settings/yoga_camera_preference.dart';
import '../../yoga/camera_view/widgets/yoga_exercise_review_sheet.dart';
import '../ui/yoga_blaze_camera_stage.dart';
import '../ui/yoga_blaze_coach_scheduler.dart';
import '../yoga/yoga_wrist_balloon_advance.dart';
import '../../yoga/voice/yoga_practice_audio.dart';
import '../../yoga/voice/yoga_practice_voice.dart';
import '../ui/yoga_blaze_lite_hud.dart';
import '../ui/yoga_pose_reference_image.dart';
import '../yoga/yoga_canvas_metrics.dart';
import '../yoga/yoga_landmark_pipeline.dart';
/// Blaze camera (isolated layer) + lightweight HUD (separate rebuilds).
class YogaBlazePracticeScreen extends StatefulWidget {
  const YogaBlazePracticeScreen({
    super.key,
    required this.title,
    required this.yogaCodeId,
    this.useFrontCamera,
    this.imgPath = '',
    this.metValue = 2.0,
    this.allYogaNames = const [],
    this.routineId,
    this.yogaId,
    this.categoryId,
    this.sets,
    this.seconds,
    this.initialYogaIndex = 0,
    this.initialSet = 1,
    this.sequenceConfig = const YogaSequenceConfig(isSequence: false),
  });

  factory YogaBlazePracticeScreen.fromLaunchArgs(
    YogaExerciseLaunchArgs args, {
    required int yogaCodeId,
    int? initialYogaIndex,
    int initialSet = 1,
    int? initialYogaId,
    bool? useFrontCamera,
    Key? key,
  }) {
    return YogaBlazePracticeScreen(
      key: key,
      title: args.title,
      yogaCodeId: yogaCodeId,
      useFrontCamera: useFrontCamera,
      imgPath: args.imgPath,
      metValue: args.metValue,
      allYogaNames: args.allYogaNames,
      routineId: args.routineId,
      yogaId: initialYogaId ?? args.yogaId,
      categoryId: args.categoryId,
      sets: args.sets,
      seconds: args.seconds,
      initialYogaIndex: initialYogaIndex ?? args.initialYogaIndex,
      initialSet: initialSet,
      sequenceConfig: args.sequenceConfig,
    );
  }

  YogaExerciseLaunchArgs get launchArgs => YogaExerciseLaunchArgs(
        title: title,
        imgPath: imgPath,
        metValue: metValue,
        allYogaNames: allYogaNames,
        routineId: routineId,
        yogaId: yogaId,
        yogaCodeId: yogaCodeId,
        categoryId: categoryId,
        sets: sets,
        seconds: seconds,
        initialYogaIndex: initialYogaIndex,
        sequenceConfig: sequenceConfig,
      );

  final String title;
  final int yogaCodeId;
  final bool? useFrontCamera;
  final String imgPath;
  final double metValue;
  final List<String> allYogaNames;
  final int? routineId;
  final int? yogaId;
  final int? categoryId;
  final int? sets;
  final int? seconds;
  final int initialYogaIndex;
  final int initialSet;
  final YogaSequenceConfig sequenceConfig;

  @override
  State<YogaBlazePracticeScreen> createState() =>
      _YogaBlazePracticeScreenState();
}

class _YogaBlazePracticeScreenState extends State<YogaBlazePracticeScreen>
    with WidgetsBindingObserver {
  final _hudKey = GlobalKey<_BlazeHudState>();
  final _cameraKey = GlobalKey<_BlazeCameraLayerState>();
  /// Per-screen keys — static keys collide when two practice screens overlap
  /// (e.g. pushReplacement mounting the new screen before the old is disposed).
  final _previewKey = GlobalKey();
  final _balloonKey = GlobalKey();
  final _cameraBusy = ValueNotifier<bool>(true);
  final _voice = YogaPracticeVoice();
  final _audio = YogaPracticeAudio();
  Timer? _holdAudioTick;
  bool _wasHoldTimerRunning = false;

  late final int _totalSets;
  late final int _requiredSeconds;
  late int _currentSet;
  late final String _imageUrl;
  bool _practiceStarted = false;
  bool _activityLogged = false;
  bool _activityEnterLogged = false;

  @override
  void initState() {
    super.initState();
    Calculation.isAccuracyPaused = false;
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _totalSets = widget.sets ?? 3;
    _requiredSeconds = widget.seconds ?? 20;
    _currentSet = widget.initialSet;
    _imageUrl = resolveYogaPoseImageUrl(widget.imgPath);
    YogaSequenceRuntime.configure(widget.sequenceConfig);
    YogaSequenceRuntime.setCoverImagePathForActivity(widget.imgPath);
    Calculation.timer
      ..stop()
      ..reset();
    YogaBlazeActivityLogger.clearSessionKey(widget.launchArgs);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_logActivityOnEnter());
    });
    Calculation.onAfterPoseEvaluated = _onAfterPoseEvaluated;
    unawaited(_initSessionAudio());
    _holdAudioTick = Timer.periodic(const Duration(seconds: 1), (_) {
      _tickHoldAudioCues();
    });
    unawaited(YogaScreenWake.acquire());
  }

  Future<void> _initSessionAudio() async {
    await _audio.startBackgroundMusic();
    if (!mounted) return;
    await _voice.ensureReady();
    if (!mounted) return;
    if (YogaSequenceRuntime.isActiveSession) {
      await _voice.speakSequenceStep(Calculation.currentPoseIndex);
    }
  }

  void _tickHoldAudioCues() {
    if (!mounted) return;
    final running = Calculation.timer.isRunning;
    if (!running) {
      if (_wasHoldTimerRunning) _audio.resetHoldIntervalCues();
      _wasHoldTimerRunning = false;
      return;
    }
    _wasHoldTimerRunning = true;
    final holdSec = Calculation.timer.elapsed.inSeconds;
    if (holdSec > 0 && holdSec % 10 == 0) {
      unawaited(_audio.playHoldIntervalCue(holdSec));
    }
  }

  void _onAfterPoseEvaluated() {
    if (!mounted) return;
    if (YogaSequenceRuntime.isActiveSession) {
      unawaited(_voice.speakSequenceStep(Calculation.currentPoseIndex));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(YogaScreenWake.reassertIfHeld());
        unawaited(_audio.resumeBackground());
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.inactive:
        unawaited(_audio.pauseAll());
        break;
      default:
        break;
    }
  }

  Future<void> _logActivityOnEnter() async {
    if (_activityEnterLogged) return;
    _activityEnterLogged = true;
    await YogaBlazeActivityLogger.logAttemptOnEnter(
      args: widget.launchArgs,
      yogaId: widget.yogaId ?? widget.yogaCodeId,
    );
  }

  Future<void> _logActivityOnExit() async {
    if (_activityLogged) return;
    _activityLogged = true;

    final hold = Calculation.timer.elapsed.inSeconds;
    if (widget.launchArgs.routineId != null &&
        _practiceStarted &&
        hold >= 5) {
      await YogaBlazeRoutineProgress.markCurrentSet(
        args: widget.launchArgs,
        currentYogaId: widget.yogaId ?? widget.yogaCodeId,
        currentSet: _currentSet,
        totalSets: _totalSets,
      );
    }

    if (_practiceStarted || _activityEnterLogged) {
      await YogaBlazeActivityLogger.logAttemptOnExit(
        args: widget.launchArgs,
        yogaId: widget.yogaId ?? widget.yogaCodeId,
        force: true,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_logActivityOnExit());
    Calculation.onAfterPoseEvaluated = null;
    _holdAudioTick?.cancel();
    unawaited(_voice.dispose());
    unawaited(_audio.dispose());
    _cameraBusy.dispose();
    Calculation.timer.stop();
    unawaited(YogaScreenWake.release());
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  void _onPoseEvaluated() {
    _practiceStarted = true;
    _hudKey.currentState?.syncFromCalculation(
      requiredSeconds: _requiredSeconds,
      totalSets: _totalSets,
      currentSet: _currentSet,
      yogaIndex: widget.initialYogaIndex,
      yogaNameCount:
          widget.allYogaNames.isEmpty ? 1 : widget.allYogaNames.length,
    );
  }

  Future<void> _handleAdvance({bool skipHoldCheck = false}) async {
    if (_currentSet < _totalSets) {
      await YogaBlazeSessionAdvance.advanceToNextSet(
        args: widget.launchArgs,
        currentYogaId: widget.yogaId ?? widget.yogaCodeId,
        currentSet: _currentSet,
        totalSets: _totalSets,
      );
      if (!mounted) return;
      setState(() => _currentSet++);
      _hudKey.currentState?.resetBalloon();
      return;
    }

    _hudKey.currentState?.resetBalloon();
    await YogaBlazeSessionAdvance.goToNextYoga(
      context,
      args: widget.launchArgs,
      currentYogaIndex: widget.initialYogaIndex,
      currentYogaId: widget.yogaId ?? widget.yogaCodeId,
      currentSet: _currentSet,
      totalSets: _totalSets,
      requiredSeconds: _requiredSeconds,
      skipHoldCheck: skipHoldCheck,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _BlazeCameraLayer(
          key: _cameraKey,
          previewKey: _previewKey,
          title: widget.title,
          yogaCodeId: widget.yogaCodeId,
          useFrontCamera: widget.useFrontCamera,
          busyListenable: _cameraBusy,
          onPoseEvaluated: _onPoseEvaluated,
          onPracticeReady: () => _practiceStarted = true,
        ),
        _BlazeHud(
          key: _hudKey,
          previewKey: _previewKey,
          balloonKey: _balloonKey,
          title: widget.title,
          imageUrl: _imageUrl,
          requiredSeconds: _requiredSeconds,
          currentSet: _currentSet,
          totalSets: _totalSets,
          yogaNameCount:
              widget.allYogaNames.isEmpty ? 1 : widget.allYogaNames.length,
          voice: _voice,
          onBack: () async {
            await _logActivityOnExit();
            Calculation.timer.stop();
            if (context.mounted) Navigator.of(context).maybePop();
          },
          onToggleCamera: () => _cameraKey.currentState?.toggleCamera(),
          onAdvance: () => unawaited(_handleAdvance(skipHoldCheck: true)),
          cameraBusy: _cameraBusy,
        ),
      ],
    );
  }
}

// ── Camera layer: rebuilds only for camera load/switch ─────────────────────

class _BlazeCameraLayer extends StatefulWidget {
  const _BlazeCameraLayer({
    super.key,
    required this.previewKey,
    required this.title,
    required this.yogaCodeId,
    required this.onPoseEvaluated,
    required this.busyListenable,
    this.onPracticeReady,
    this.useFrontCamera,
  });

  final GlobalKey previewKey;
  final String title;
  final int yogaCodeId;
  final VoidCallback onPoseEvaluated;
  final ValueNotifier<bool> busyListenable;
  final VoidCallback? onPracticeReady;
  final bool? useFrontCamera;

  @override
  State<_BlazeCameraLayer> createState() => _BlazeCameraLayerState();
}

class _BlazeCameraLayerState extends State<_BlazeCameraLayer>
    with WidgetsBindingObserver {
  final _mpService = PoseLandmarkerService();
  final _landmarks = ValueNotifier<List<PoseLandmark>>(const []);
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
  late final PoseLandmarkStabilizer _landmarkStabilizer =
      PoseLandmarkStabilizer.forBlazePerformance(CameraPerformanceSettings.load());
  double _previewAspect = 3 / 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_boot());
  }

  Future<void> _boot() async {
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

      await _mpService.start();
      _mpSub ??= _mpService.landmarkFrames.listen(_onLandmarks);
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
    final stable = _landmarkStabilizer.process(frame);
    _landmarks.value = stable;
    final pipelineFrame = PoseLandmarkFrame(
      timestampMs: frame.timestampMs,
      landmarks: frame.landmarks,
    );
    unawaited(
      runBackendYogaFromLandmarks(
        landmarkFrame: pipelineFrame,
        exerciseTitle: widget.title,
        yogaCodeId: widget.yogaCodeId,
      ).then((_) {
        if (!mounted || _tearingDown) return;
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
      _landmarkStabilizer.reset();
      _previewAspect = _previewContentAspect(opened.controller);
      setState(() {
        _handle = opened;
        _pipelineReady = true;
        _switchingCamera = false;
      });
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
    _mpService.processCameraFrame(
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

  Future<void> toggleCamera() async {
    if (_switchingCamera || _starting) return;
    setState(() => _switchingCamera = true);
    widget.busyListenable.value = true;
    await _stopCamera();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _useFrontCamera = !_useFrontCamera;
    await YogaCameraPreference.saveUseFrontCamera(_useFrontCamera);
    _landmarkStabilizer.reset();
    await _startCamera();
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
    WidgetsBinding.instance.removeObserver(this);
    _mpSub?.cancel();
    _mpSub = null;
    unawaited(_stopCamera());
    // Single release: the native plugin ref-counts sessions, so `dispose` only
    // tears the landmarker down once no other screen (e.g. the next yoga) is
    // using it. Calling both stop() and dispose() would double-decrement.
    unawaited(_mpService.dispose());
    _landmarkStabilizer.reset();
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

// ── HUD layer: isolated setState, throttled ─────────────────────────────────

class _BlazeHud extends StatefulWidget {
  const _BlazeHud({
    super.key,
    required this.previewKey,
    required this.balloonKey,
    required this.title,
    required this.imageUrl,
    required this.requiredSeconds,
    required this.currentSet,
    required this.totalSets,
    required this.yogaNameCount,
    required this.voice,
    required this.onBack,
    required this.onToggleCamera,
    required this.onAdvance,
    required this.cameraBusy,
  });

  final GlobalKey previewKey;
  final GlobalKey balloonKey;
  final String title;
  final String imageUrl;
  final int requiredSeconds;
  final int currentSet;
  final int totalSets;
  final int yogaNameCount;
  final YogaPracticeVoice voice;
  final VoidCallback onBack;
  final VoidCallback onToggleCamera;
  final VoidCallback onAdvance;
  final ValueNotifier<bool> cameraBusy;

  @override
  State<_BlazeHud> createState() => _BlazeHudState();
}

class _BlazeHudState extends State<_BlazeHud> {
  int _accuracy = 0;
  String _status = '';
  bool _showCoach = false;
  bool _showBalloon = false;
  bool _showNextYoga = false;
  bool _showSwitchSet = false;
  DateTime? _lastHudPaint;
  bool _cameraBusy = true;
  final _coachScheduler = YogaBlazeCoachScheduler();
  Timer? _wristAdvanceTimer;

  @override
  void initState() {
    super.initState();
    widget.cameraBusy.addListener(_cameraBusyChanged);
    _cameraBusy = widget.cameraBusy.value;
  }

  void _cameraBusyChanged() {
    final v = widget.cameraBusy.value;
    if (v == _cameraBusy) return;
    setState(() => _cameraBusy = v);
  }

  @override
  void dispose() {
    widget.cameraBusy.removeListener(_cameraBusyChanged);
    _stopWristAdvanceWatch();
    _coachScheduler.dispose();
    super.dispose();
  }

  void _stopWristAdvanceWatch() {
    _wristAdvanceTimer?.cancel();
    _wristAdvanceTimer = null;
  }

  void _syncWristAdvanceWatch({required bool armed}) {
    if (!armed) {
      _stopWristAdvanceWatch();
      return;
    }
    if (_wristAdvanceTimer != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || (!_showBalloon && !_showNextYoga)) return;
      _startWristAdvanceTimer();
    });
  }

  void _startWristAdvanceTimer() {
    if (_wristAdvanceTimer != null) return;
    _wristAdvanceTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) {
        if (!mounted) return;
        if (!YogaWristBalloonAdvance.shouldTriggerAdvance(
          previewKey: widget.previewKey,
          balloonKey: widget.balloonKey,
        )) {
          return;
        }
        _stopWristAdvanceWatch();
        resetBalloon();
        widget.onAdvance();
      },
    );
  }

  void resetBalloon() {
    _stopWristAdvanceWatch();
    if (!_showBalloon && !_showNextYoga) return;
    setState(() {
      _showBalloon = false;
      _showNextYoga = false;
      _showSwitchSet = false;
    });
  }

  void syncFromCalculation({
    required int requiredSeconds,
    required int totalSets,
    required int currentSet,
    required int yogaIndex,
    required int yogaNameCount,
  }) {
    final body = Calculation.validFrameCount > Calculation.skipValidFrames;
    final live = Calculation.accuracy;
    final acc = (!body || live <= 0) ? 0 : live;
    final status = Calculation.res;

    final now = DateTime.now();
    final force = acc == 0 && _accuracy != 0;
    if (!force &&
        _lastHudPaint != null &&
        now.difference(_lastHudPaint!) < const Duration(milliseconds: 100)) {
      return;
    }
    final hold = Calculation.timer.isRunning
        ? Calculation.timer.elapsed.inSeconds
        : 0;
    final peak = Calculation.maxAccuracy;
    final meetsAcc = acc >= 65 || peak >= 65 || _accuracy >= 65;
    var switchSet = _showSwitchSet;
    if (!YogaSequenceRuntime.isActiveSession &&
        Calculation.timer.isRunning &&
        hold >= requiredSeconds &&
        meetsAcc &&
        currentSet < totalSets) {
      switchSet = true;
    }

    _coachScheduler.sync(
      displayedAccuracy: acc.toDouble(),
      onChanged: (v) {
        if (!mounted || v == _showCoach) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || v == _showCoach) return;
          setState(() => _showCoach = v);
        });
      },
      onCoachPulse: (visible) {
        if (visible) unawaited(widget.voice.speakLowAccuracyAlert());
      },
      onCoachEnd: () => unawaited(widget.voice.stop()),
    );
    final coach = _coachScheduler.visible;

    var balloon = _showBalloon;
    var nextYoga = _showNextYoga;
    if (!YogaSequenceRuntime.isActiveSession &&
        currentSet >= totalSets &&
        yogaNameCount > 1 &&
        yogaIndex < yogaNameCount - 1) {
      final meets = Calculation.timer.isRunning &&
          hold >= requiredSeconds &&
          meetsAcc;
      if (meets) {
        balloon = true;
        nextYoga = true;
      }
    }

    if (!force &&
        acc == _accuracy &&
        status == _status &&
        switchSet == _showSwitchSet &&
        coach == _showCoach &&
        balloon == _showBalloon &&
        nextYoga == _showNextYoga) {
      return;
    }

    final armWrist = balloon || nextYoga;
    _lastHudPaint = now;
    setState(() {
      _accuracy = acc;
      _status = status;
      _showCoach = coach;
      _showBalloon = balloon;
      _showNextYoga = nextYoga;
      _showSwitchSet = switchSet;
    });
    _syncWristAdvanceWatch(armed: armWrist);
  }

  void _onCoachOverlayFinished() {
    _coachScheduler.onBurstAnimationComplete(
      (v) {
        if (!mounted || v == _showCoach) return;
        setState(() => _showCoach = v);
      },
      () => unawaited(widget.voice.stop()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showSkip =
        widget.yogaNameCount > 1 && !_showBalloon && !_showNextYoga;

    return IgnorePointer(
      ignoring: false,
      child: YogaBlazeLiteHud(
        title: widget.title,
        balloonKey: widget.balloonKey,
        imageUrl: widget.imageUrl,
        accuracy: _accuracy,
        currentSet: widget.currentSet,
        totalSets: widget.totalSets,
        requiredSeconds: widget.requiredSeconds,
        showCoachImage: _showCoach,
        showBalloon: _showBalloon,
        showNextYoga: _showNextYoga,
        showSkip: showSkip,
        showSwitchSet: _showSwitchSet,
        cameraLoading: _cameraBusy,
        cameraSwitching: _cameraBusy,
        onBack: widget.onBack,
        onToggleCamera: widget.onToggleCamera,
        onAdvance: widget.onAdvance,
        onReview: () => showYogaExerciseReviewSheet(context, widget.title),
        onCoachOverlayFinished: _onCoachOverlayFinished,
      ),
    );
  }
}