import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_config.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import '../../yoga/voice/yoga_practice_audio.dart';
import '../../yoga/voice/yoga_practice_voice.dart';
import '../camera/engine/yoga_camera_engine.dart';
import '../accuracy/yoga_accuracy_display_controller.dart';
import '../session/yoga_blaze_activity_logger.dart';
import '../session/yoga_blaze_session_advance.dart';
import '../session/yoga_routine_complete_flow.dart';
import '../session/yoga_session_manager.dart';
import '../session/yoga_timer_manager.dart';
import '../ui/yoga_routine_complete_dialog.dart';
import '../settings/screen_wake.dart';
import '../ui/yoga_pose_reference_image.dart';
import '../debug/landmark/yoga_landmark_benchmark_screen.dart';
import '../debug/overlay/overlay_landmark_debug_panel.dart';
import 'yoga_blaze_practice_hud.dart';

/// Production yoga practice — lightweight composition over [YogaCameraEngine] + HUD.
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
  final _hudKey = GlobalKey<YogaBlazePracticeHudState>();
  final _cameraKey = GlobalKey<YogaCameraEngineState>();
  final _previewKey = GlobalKey();
  final _balloonKey = GlobalKey();
  final _cameraBusy = ValueNotifier<bool>(true);
  final _voice = YogaPracticeVoice();
  final _audio = YogaPracticeAudio();
  Timer? _holdAudioTick;
  bool _wasHoldTimerRunning = false;

  late final int _totalSets;
  late final int _requiredSeconds;
  late final String _imageUrl;
  late final YogaTimerManager _timerManager;
  late final YogaSessionManager _sessionManager;
  late final YogaAccuracyDisplayController _accuracyDisplay;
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
    _imageUrl = resolveYogaPoseImageUrl(widget.imgPath);
    _timerManager = YogaTimerManager();
    _sessionManager = YogaSessionManager(
      launchArgs: widget.launchArgs,
      timerManager: _timerManager,
      totalSets: _totalSets,
      requiredSeconds: _requiredSeconds,
      initialSet: widget.initialSet,
      initialYogaIndex: widget.initialYogaIndex,
    );
    _timerManager.startSessionElapsed();
    _accuracyDisplay = YogaAccuracyDisplayController()..start();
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

    final snap = _timerManager.captureSnapshot();
    _timerManager.pauseSessionElapsed();

    if (_practiceStarted) {
      await _sessionManager.saveProgressBeforeExit();
    }

    if (_practiceStarted || _activityEnterLogged) {
      await YogaBlazeActivityLogger.logAttemptOnExit(
        args: widget.launchArgs,
        yogaId: widget.yogaId ?? widget.yogaCodeId,
        force: true,
        snapshot: snap,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_logActivityOnExit());
    Calculation.onAfterPoseEvaluated = null;
    _holdAudioTick?.cancel();
    _timerManager.dispose();
    _accuracyDisplay.dispose();
    unawaited(_voice.dispose());
    unawaited(_audio.dispose());
    _cameraBusy.dispose();
    Calculation.timer.stop();
    unawaited(YogaScreenWake.release());
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  void _syncHudFromCalculation() {
    _hudKey.currentState?.syncFromCalculation(
      requiredSeconds: _requiredSeconds,
      totalSets: _totalSets,
      currentSet: _sessionManager.currentSet,
      yogaIndex: _sessionManager.currentYogaIndex,
      yogaNameCount:
          widget.allYogaNames.isEmpty ? 1 : widget.allYogaNames.length,
    );
  }

  void _onPoseEvaluated() {
    _practiceStarted = true;
    _sessionManager.checkSequenceNaturalComplete(
      context,
      onUiChanged: _syncHudFromCalculation,
    );
    _syncHudFromCalculation();
  }

  Future<void> _handleAdvance({bool skipHoldCheck = false}) async {
    _hudKey.currentState?.resetBalloon();
    _timerManager.cancelAutoAdvance();
    if (!skipHoldCheck) {
      final hold = Calculation.timer.elapsed.inSeconds;
      if (hold < _requiredSeconds || Calculation.maxAccuracy < 65) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Hold the pose correctly for $_requiredSeconds seconds '
                'with 65%+ accuracy',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        return;
      }
    }
    await _sessionManager.advanceAfterHoldMet(
      context,
      onRoutineComplete: _showRoutineCompleteDialog,
    );
    if (mounted) setState(() {});
  }

  Future<void> _showRoutineCompleteDialog(BuildContext context) async {
    await showYogaRoutineCompleteDialog(
      context,
      poseCount: widget.allYogaNames.isEmpty ? 1 : widget.allYogaNames.length,
      totalSets: _totalSets,
      onPracticeAgain: () {
        unawaited(
          YogaBlazeSessionAdvance.openPracticeAtYogaIndex(
            context,
            args: widget.launchArgs,
            targetIndex: 0,
          ),
        );
      },
      onContinue: () {
        unawaited(
          leaveAfterRoutineComplete(
            context: context,
            args: widget.launchArgs,
            session: _sessionManager,
            timerManager: _timerManager,
            audio: _audio,
            voice: _voice,
            logExit: _logActivityOnExit,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        YogaCameraEngine(
          key: _cameraKey,
          previewKey: _previewKey,
          title: widget.title,
          yogaCodeId: widget.yogaCodeId,
          useFrontCamera: widget.useFrontCamera,
          busyListenable: _cameraBusy,
          onPoseEvaluated: _onPoseEvaluated,
          onPracticeReady: () => _practiceStarted = true,
          framingVoice: _voice,
        ),
        YogaBlazePracticeHud(
          key: _hudKey,
          previewKey: _previewKey,
          balloonKey: _balloonKey,
          title: widget.title,
          imageUrl: _imageUrl,
          requiredSeconds: _requiredSeconds,
          currentSet: _sessionManager.currentSet,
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
          onSkipPose: () async {
            await _sessionManager.handleSkipPoseTap(context);
            if (mounted) _syncHudFromCalculation();
          },
          cameraBusy: _cameraBusy,
          accuracyDisplay: _accuracyDisplay,
          session: _sessionManager,
        ),
        if (kDebugMode)
          Positioned(
            left: 8,
            top: 56,
            right: 8,
            child: SafeArea(
              child: OverlayLandmarkDebugPanel(
                onModeChanged: () =>
                    _cameraKey.currentState?.reloadOverlayLandmarkMode(),
              ),
            ),
          ),
        if (kDebugMode)
          Positioned(
            right: 12,
            bottom: 96,
            child: SafeArea(
              child: FloatingActionButton.small(
                heroTag: 'landmark_benchmark',
                tooltip: 'Landmark A/B benchmark',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const YogaLandmarkBenchmarkScreen(),
                    ),
                  );
                },
                child: const Icon(Icons.analytics_outlined),
              ),
            ),
          ),
      ],
    );
  }
}
