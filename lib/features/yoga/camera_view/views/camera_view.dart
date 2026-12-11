// ignore_for_file: non_constant_identifier_names, unused_element, use_build_context_synchronously, empty_catches

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:get/get.dart';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../pose_detection/camera_pose_frame.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../app/common/utils/app_bottom_sheet.dart';
import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../app/common/widgets_lib/flash_snack_bar/flash_snack_bar_show.dart';
import '../../../../app/core/api_end_points/uri_constants.dart';
import '../../../../app/core/config/env_config.dart';
import '../../../../app/core/config/globals.dart';
import '../../../home_screen/controller/home_controller.dart';
import '../../activity_page/helpers/yoga_activity_refresh.dart';
import '../../activity_page/helpers/yoga_activity_user_id.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../../../styles/themes/app_typography.dart';
import '../../yoga_calculation/calculation.dart';
import '../../yoga_calculation/calculation_controller.dart';
import '../../yoga_sequence/yoga_sequence_config.dart';
import '../../yoga_sequence/yoga_sequence_runtime.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import '../controllers/feedback_suggestion_controller.dart';
import '../models/feedback_suggestion_models.dart';
import '../services/camera_api_service.dart';
import '../controllers/camera_view_controller.dart';
import '../../../performance/services/camera_performance_settings.dart';
import '../utils/android_camera_tuning.dart';
import '../utils/camera_image_utils.dart';
import '../utils/yoga_camera_session.dart';
import '../widgets/camera_preview_widget.dart';
import '../widgets/review_button_widget.dart';
import '../widgets/switch_camera_button.dart';
import '../widgets/accuracy_gauge_widget.dart';
import '../widgets/low_accuracy_coach_overlay.dart';
import '../widgets/yoga_eval_status_dot.dart';
import '../../../../widgets/app_loader/app_loading_dots.dart';
import '../../widgets/yoga_elegant_loader.dart';
import '../../widgets/yoga_loader_scenario.dart';
import '../../../home_screen/view/helpers/home_routine_select_opener.dart';
import '../../../home_screen/view/routine_detail_route_names.dart';
import '../../../home_screen/view/yoga_detail_page.dart';

const String _kYogaSkipWarningHiddenPref = 'yoga_camera_skip_warning_dont_show';
const String _kYogaImageBase =
    'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/';

class CameraView extends StatefulWidget {
  const CameraView({
    super.key,
    required this.customPaint,
    this.poseOverlayNotifier,
    required this.onImage,
    required this.exercise_title,
    required this.exercise_imgPath,
    required this.allYogaNames,
    this.onCameraFeedReady,
    this.onDetectorViewModeChanged,
    this.onCameraLensDirectionChanged,
    this.initialCameraLensDirection = CameraLensDirection.front,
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
    /// When set (e.g. `1`), every Nth frame is sent to async Blaze pose — use `1` for event-stream pose.
    this.poseInferenceStride,
  });
  final double exercise_metValue;
  final CustomPaint? customPaint;
  final ValueNotifier<CustomPaint?>? poseOverlayNotifier;
  final FutureOr<void> Function(CameraPoseFrame frame) onImage;
  final VoidCallback? onCameraFeedReady;
  final VoidCallback? onDetectorViewModeChanged;
  final Function(CameraLensDirection direction)? onCameraLensDirectionChanged;
  final CameraLensDirection initialCameraLensDirection;
  final String exercise_title;
  final String exercise_imgPath;
  final List<String> allYogaNames;
  final ValueNotifier<String>? yogaNameNotifier;
  final ValueNotifier<int?>? yogaCodeIdNotifier;
  final ValueNotifier<String>? yogaImgPathNotifier;
  final int? poseInferenceStride;

  // Routine progress tracking parameters
  final int? routineId;
  final int? yogaId;
  final int? categoryId;

  // Yoga configuration from home screen
  final int? sets;
  final int? seconds;
  final int initialYogaIndex;
  final YogaSequenceConfig sequenceConfig;

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  bool _initialized = false;

  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  late AudioPlayer _audioPlayer;
  late AudioPlayer _intervalAudioPlayer;
  FlutterTts? _sequenceTts;
  int _lastSpokenSequenceStep = -1;
  bool _audioDisposed = false;
  Future<void> _audioSerial = Future.value();
  int _cameraIndex = -1;
  bool _changingCameraLens = false;
  late String feedback = "";
  late String feedbackText = "";
  String? Selected = '';
  final TextEditingController _reviewController = TextEditingController();
  double? accuracy1 = 0;
  Timer? _timer;
  int _elapsedseconds = 0;
  final ValueNotifier<double> _displayedAccuracy = ValueNotifier(0.0);
  final ValueNotifier<bool> _lowAccuracyCoachVisible = ValueNotifier(false);
  static const Duration _coachInitialDelay = Duration(seconds: 5);
  static const Duration _coachRepeatInterval = Duration(seconds: 15);
  static const Duration _coachPulseVisible = Duration(seconds: 6);
  static const int _coachCorrectAccuracyMin = 51;
  bool _coachInLowBand = false;
  Timer? _coachScheduleTimer;
  Timer? _coachPulseHideTimer;
  double targetAccuracy = 0.0;
  Timer? accuracyTimer;
  bool timerReachedSixty = false;
  ConnectivityResult _connectivityResult = ConnectivityResult.none;
  bool _isInternetFast = true;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  String? username = "";
  bool _isSwitchingCamera = false;
  DateTime? _lastCameraSwitchAt;
  int _mlProcessFrameCounter = 0;
  /// MLKit still processing the previous frame (skip new frames).
  bool _poseFrameInFlight = false;
  bool _isDisposed = false;
  bool _isStreaming = false;
  static const Duration _cameraSwitchCooldown = Duration(seconds: 4);
  int get _mlFrameStride => CameraPerformanceSettings.mlFrameStride;

  int get _effectiveMlStride {
  final override = widget.poseInferenceStride;
    if (override != null && override > 0) return override;
    var stride = _mlFrameStride;
    if (_cameraIndex >= 0 && _cameraIndex < _cameras.length) {
      stride += AndroidCameraTuning.mlStrideBonusForLens(
        _cameras[_cameraIndex].lensDirection,
      );
    }
    if (_poseFrameInFlight &&
        _poseInFlightSince != null &&
        DateTime.now().difference(_poseInFlightSince!) >
            const Duration(milliseconds: 200)) {
      stride += 3;
    }
    return stride;
  }

  DateTime? _poseInFlightSince;

  /// True while the serialized camera start sequence runs (initial load or restart).
  bool _cameraFeedStarting = false;
  bool _cameraInitInProgress = true;
  bool _cameraStartHadError = false;
  String? _cameraInitErrorTitle;
  String? _cameraInitErrorSubtitle;
  bool _isCameraSwitchDisabled = true; // Disable on initial load
  Timer? _cameraSwitchEnableTimer;
  Timer? _mlWarmupFallbackTimer;
  Timer? _cameraStartSlowTimer;
  bool _cameraStartTakingLong = false;

  /// False while stopping the stream or before `startImageStream` completes.
  /// Skips ML / InputImage work during teardown (see also NV21 / Samsung races).
  bool _ingestCameraFrames = false;

  Future<void> _enqueueCameraOp(Future<void> Function() op) {
    return YogaCameraSession.run(() async {
      try {
        await op().timeout(
          const Duration(seconds: 28),
          onTimeout: () async {
            debugPrint('Camera op timed out â€” releasing hardware');
            await _hardReleaseAllCameraResources();
            throw TimeoutException('Camera operation timed out');
          },
        );
      } on TimeoutException {
        _cameraStartHadError = true;
        _safeSetState(() {});
        rethrow;
      }
    });
  }

  Future<void> _hardReleaseAllCameraResources() async {
    _ingestCameraFrames = false;
    _isStreaming = false;
    _poseFrameInFlight = false;
    _cameraStartSlowTimer?.cancel();
    _cameraStartSlowTimer = null;

    final c = _controller;
    _controller = null;
    _safeSetState(() {});

    if (c != null) {
      await _releaseCameraHardware(c, detachPreviewFirst: false);
    }

    YogaCameraSession.resetQueue();
    await Future.delayed(AndroidCameraTuning.beforeNewControllerDelay);
  }

  Future<void> _retryCameraFromScratch() async {
    if (_exitingSession || _isDisposed) return;
    _cameraStartHadError = false;
    _cameraStartTakingLong = false;
    _cameraInitErrorTitle = null;
    _cameraInitErrorSubtitle = null;

    await _hardReleaseAllCameraResources();
    _cameras = [];
    _cameraIndex = -1;
    await _initialize();
  }

  /// Full teardown + new controller (new yoga in routine).
  Future<void> _coldRestartCameraSession() async {
    widget.poseOverlayNotifier?.value = null;
    _mlProcessFrameCounter = 0;
    _poseFrameInFlight = false;
    _mlWarmupFramesSkipped = Calculation.logicPreloaded
        ? _mlWarmupFrameCount
        : 0;

    await _enqueueCameraOp(() async {
      if (_exitingSession || _isDisposed) return;
      _safeSetState(() {
        _changingCameraLens = true;
        _cameraStartHadError = false;
      });
      try {
        await _stopLiveFeedCore(submitSessionData: false);
        if (_exitingSession || _isDisposed) return;
        await Future.delayed(AndroidCameraTuning.beforeNewControllerDelay);
        await _startLiveFeedCore(lensSwitch: false);
      } finally {
        _safeSetState(() => _changingCameraLens = false);
      }
    });
  }

  bool _canShowCameraPreview() {
    if (_exitingSession) return false;
    final c = _controller;
    if (c == null) return false;
    try {
      return c.value.isInitialized;
    } on CameraException {
      return false;
    }
  }

  void _safeSetState(VoidCallback fn) {
    if (!mounted || _isDisposed) return;
    setState(fn);
  }

  /// Strict order: stop stream â†’ dispose â†’ optional null on widget controller.
  Future<void> _releaseCameraHardware(
    CameraController controller, {
    bool detachPreviewFirst = true,
  }) async {
    _ingestCameraFrames = false;
    _isStreaming = false;
    _poseFrameInFlight = false;

    if (detachPreviewFirst && _controller == controller) {
      _controller = null;
      _safeSetState(() {});
      if (mounted && !_isDisposed) {
        await WidgetsBinding.instance.endOfFrame;
      }
    }

    try {
      if (controller.value.isInitialized && controller.value.isStreamingImages) {
        await controller.stopImageStream().timeout(
          const Duration(seconds: 2),
          onTimeout: () {},
        );
      }
    } catch (e) {
      debugPrint('stopImageStream: $e');
    }
    _isStreaming = false;

    await Future.delayed(AndroidCameraTuning.afterStopImageStreamDelay);

    try {
      await controller.dispose().timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
    } catch (e) {
      debugPrint('controller.dispose: $e');
    }

    await Future.delayed(AndroidCameraTuning.afterDisposeDelay);
  }

  /// @deprecated Use [_releaseCameraHardware].
  Future<void> _detachAndDisposeCamera(CameraController c) =>
      _releaseCameraHardware(c, detachPreviewFirst: true);
  int get _mlWarmupFrameCount => CameraPerformanceSettings.mlWarmupFrameCount;

  Map<String, dynamic> _sessionData = {};
  late String currentPose = "";
  late int ValidPoses = 0;
  late AnimationController _animationController;
  late AnimationController _cameraSwitchAnimController;
  // ML pose detection warm-up
  int _mlWarmupFramesSkipped = 0; // Counter for skipped warm-up frames

  // Yoga switching state
  int _currentYogaIndex = 0; // Initialize with default value
  int? _currentYogaId; // Track current yoga's ID dynamically
  late String _currentYogaName; // Track current yoga name for pose detection
  late String _currentYogaImgPath; // Track current yoga image for display
  bool _yogaSwitchCooldown =
      false; // Prevent auto-completion right after switch
  int _currentSet = 1;
  late int _totalSets; // Will be initialized from widget.sets or default to 3
  late int
      _requiredSeconds; // Will be initialized from widget.seconds or default to 20
  final Set<String> _completedYogas = {}; // Track completed yogas
  bool _sequenceCompleteUiShown = false;
  bool _showNextYogaButton =
      false; // Show "Next Yoga" button after all sets completed
  bool _showSwitchButton = false; // Show switch button after completion
  int _lastPlayedInterval = 0; // Track last played audio interval
  bool _isNavigatingBack = false; // Prevent multiple back button clicks
  bool _exitingSession = false; // Skip heavy work during back / dispose
  bool _pausedForLifecycle = false;
  bool _isAdvancingYoga = false; // Prevent duplicate next/auto/balloon advances

  // Auto-advance countdown
  int? _autoAdvanceCountdown; // null = inactive, 3/2/1 = counting
  Timer? _autoAdvanceTimer;

  // Balloon pop interaction (top-right after pose complete)
  bool _showBalloon = false;
  Timer? _wristCheckTimer;
  final GlobalKey _balloonKey = GlobalKey();

  // Cumulative tracking across sets for yoga_data_main submission
  int _cumulativeHoldTime = 0; // Accumulated hold time across all sets
  int _cumulativeElapsedTime = 0; // Accumulated elapsed time across all sets
  int _maxAccuracyAcrossSets = 0; // Maximum accuracy achieved across all sets
  bool _lastSetAlreadyAccumulated =
      false; // Flag to prevent double-counting last set
  final Set<String> _submittedYogaActivityKeys = {};
  bool _sessionActivitySubmitted = false;
  int _lastSequenceUiStep = 0;

  @override
  void initState() {
    super.initState();
    _ensureInitialized();
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }

  void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    // Add lifecycle observer
    WidgetsBinding.instance.addObserver(this);

    // Initialize sets and seconds from widget parameters or use defaults
    _totalSets = widget.sets ?? 3;
    _requiredSeconds = widget.seconds ?? 20;

    // Initialize current yoga ID and name from widget
    _currentYogaId = widget.yogaId;
    _currentYogaName = widget.exercise_title;
    YogaSequenceRuntime.configure(widget.sequenceConfig);
    YogaSequenceRuntime.setCoverImagePathForActivity(widget.exercise_imgPath);
    _currentYogaImgPath = _resolveInitialPoseImageUrl(widget.exercise_imgPath);
    if (YogaSequenceRuntime.isActiveSession) {
      final step0 = YogaSequenceRuntime.config
          .imageUrlForStepIndex(0, _kYogaImageBase);
      if (step0 != null) _currentYogaImgPath = step0;
    }
    _currentYogaIndex = widget.initialYogaIndex;
    _lastSequenceUiStep = -1;
    _lastSpokenSequenceStep = -1;

    _resetStateVariables();
    _loadUsername();

    // Initialize current yoga index - already set to 0 in declaration
    _currentSet = 1;
    _showSwitchButton = false;
    // Services and controllers are registered in global bindings

    _initialize();

    _monitorInternetConnection();
    _startAccuracyAnimation();
    Calculation.onAfterPoseEvaluated = () {
      if (!mounted || _exitingSession) return;
      _syncLowAccuracyCoach(_displayedAccuracy.value);
    };
    WakelockPlus.enable();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _cameraSwitchAnimController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat();
    _audioPlayer = AudioPlayer();
    _intervalAudioPlayer = AudioPlayer();
    _playBackgroundMusic();
    unawaited(_initSequenceTts());
  }

  Future<void> _initSequenceTts() async {
    if (!YogaSequenceRuntime.isActiveSession) return;
    final tts = FlutterTts();
    try {
      await tts.setVolume(1.0);
      await tts.setSpeechRate(0.48);
      await tts.setPitch(1.0);
      if (Platform.isAndroid) {
        await tts.awaitSpeakCompletion(false);
      }
      _sequenceTts = tts;
      if (mounted && !_exitingSession) {
        await _speakSequenceStepName(Calculation.currentPoseIndex);
      }
    } catch (e) {
      debugPrint('Sequence TTS init failed: $e');
    }
  }

  void _stopCoachSchedule() {
    _coachScheduleTimer?.cancel();
    _coachScheduleTimer = null;
    _coachPulseHideTimer?.cancel();
    _coachPulseHideTimer = null;
  }

  void _endCoachOverlay({bool stopTts = false, bool resetSchedule = true}) {
    if (resetSchedule) _stopCoachSchedule();
    if (_lowAccuracyCoachVisible.value) {
      _lowAccuracyCoachVisible.value = false;
    }
    if (stopTts) unawaited(_stopSequenceTts());
  }

  void _fireCoachWarningPulse() {
    if (!mounted || _exitingSession || !_coachInLowBand) return;
    _lowAccuracyCoachVisible.value = true;
    unawaited(_speakFormCoachAnnotation());
    _coachPulseHideTimer?.cancel();
    _coachPulseHideTimer = Timer(_coachPulseVisible, () {
      if (!mounted) return;
      _lowAccuracyCoachVisible.value = false;
    });
  }

  void _startCoachScheduleIfNeeded() {
    if (_coachScheduleTimer != null) return;
    _coachScheduleTimer = Timer(_coachInitialDelay, () {
      if (!mounted || !_coachInLowBand) return;
      _fireCoachWarningPulse();
      _coachScheduleTimer = Timer.periodic(_coachRepeatInterval, (_) {
        if (!mounted || !_coachInLowBand) {
          _stopCoachSchedule();
          return;
        }
        _fireCoachWarningPulse();
      });
    });
  }

  /// Uses live eval when available so sequence smoothing cannot hide low accuracy.
  int _coachEffectiveAccuracy(double displayedAcc) {
    final displayed = displayedAcc.round().clamp(0, 100);
    final live = Calculation.accuracy.clamp(0, 100);
    if (live > 0) return math.min(displayed, live);
    return displayed;
  }

  String _coachResultLabel() => Calculation.res.toLowerCase().trim();

  /// Generated yoga logic: Good 75%+, Incomplete 40-74%, Fix Position below 40%.
  bool _coachPoseIsGood(int acc) {
    final r = _coachResultLabel();
    if (r == 'good') return true;
    if (r == 'incomplete') return false;
    return acc >= _coachCorrectAccuracyMin;
  }

  bool _coachMlTrackingBody() {
    return Calculation.validFrameCount > Calculation.skipValidFrames;
  }

  bool _coachShouldWarn(int acc) {
    if (!_coachMlTrackingBody()) return false;
    if (_coachPoseIsGood(acc)) return false;
    if (Calculation.annotationType == 'false') return true;
    final r = _coachResultLabel();
    if (r == 'incomplete' || r == 'fix position') return true;
    return acc <= 50;
  }

  bool _coachMeansNoPoseDetected() => !_coachMlTrackingBody();

  void _syncLowAccuracyCoach(double displayedAcc) {
    if (_exitingSession || _mlWarmupFramesSkipped < _mlWarmupFrameCount) {
      _coachInLowBand = false;
      _endCoachOverlay(stopTts: true);
      return;
    }

    final acc = _coachEffectiveAccuracy(displayedAcc);
    final shouldWarn = _coachShouldWarn(acc);
    final poseGood = _coachPoseIsGood(acc);

    if (!shouldWarn) {
      _coachInLowBand = false;
      _endCoachOverlay(stopTts: poseGood || _coachMeansNoPoseDetected());
      return;
    }

    _coachInLowBand = true;
    _startCoachScheduleIfNeeded();
  }

  Future<void> _speakFormCoachAnnotation() async {
    final tts = _sequenceTts;
    if (tts == null) return;
    try {
      await tts.stop();
      await tts.speak('Refer to the image and do it correctly.');
    } catch (e) {
      debugPrint('Form coach TTS failed: $e');
    }
  }

  Future<void> _speakSequenceStepName(int stepIndex) async {
    if (!YogaSequenceRuntime.isActiveSession ||
        _exitingSession ||
        _audioDisposed) {
      return;
    }
    if (stepIndex == _lastSpokenSequenceStep) return;
    final title = YogaSequenceRuntime.config.stepTitle(stepIndex).trim();
    if (title.isEmpty) return;
    _lastSpokenSequenceStep = stepIndex;
    final tts = _sequenceTts;
    if (tts == null) return;
    try {
      await tts.stop();
      await tts.speak(title);
    } catch (e) {
      debugPrint('Sequence TTS speak failed: $e');
    }
  }

  Future<void> _stopSequenceTts() async {
    final tts = _sequenceTts;
    if (tts == null) return;
    try {
      await tts.stop();
    } catch (_) {}
  }

  void _loadUsername() async {
    setState(() {
      username = Globals.sharedPreferences.getString('user_id');
    });
  }

  Future<void> _playBackgroundMusic() async {
    if (_exitingSession || _audioDisposed) return;
    try {
      await _audioPlayer.setAsset('assets/audio/background.mp3');
      if (_exitingSession || _audioDisposed) return;
      await _audioPlayer.setLoopMode(LoopMode.one);
      if (_exitingSession || _audioDisposed) return;
      await _audioPlayer.play();
    } catch (e) {
      debugPrint('Background audio error: $e');
    }
  }

  Future<void> _playIntervalAudio(int seconds) async {
    if (_exitingSession || _audioDisposed) return;
    try {
      String audioFile;
      if (seconds == 10) {
        audioFile = 'assets/audio/good.wav';
      } else if (seconds == 20) {
        audioFile = 'assets/audio/KeepMoving.mp3';
      } else {
        audioFile = 'assets/audio/Excellent.mp3';
      }
      await _intervalAudioPlayer.stop();
      if (_exitingSession || _audioDisposed) return;
      await _intervalAudioPlayer.setAsset(audioFile);
      if (_exitingSession || _audioDisposed) return;
      await _intervalAudioPlayer.play();
    } catch (e) {
      debugPrint('Interval audio error: $e');
    }
  }

  void _startAccuracyAnimation() {
    accuracyTimer?.cancel();
    accuracyTimer = Timer.periodic(const Duration(milliseconds: 70), (timer) {
      if (!mounted || _exitingSession) return;

      if (!YogaSequenceRuntime.isActiveSession) {
        final live = Calculation.accuracy.toDouble();
        if (_displayedAccuracy.value != live) {
          _displayedAccuracy.value = live;
        }
        _syncLowAccuracyCoach(_displayedAccuracy.value);
        return;
      }

      targetAccuracy = Calculation.accuracy.toDouble();
      final current = _displayedAccuracy.value;
      double next = current;
      final gap = targetAccuracy - current;

      if (targetAccuracy == 0 && current > 0) {
        next = current - math.max(4.0, current * 0.18);
        if (next < 0) next = 0;
      } else if (gap.abs() < 0.5) {
        next = targetAccuracy;
      } else if (gap > 0) {
        // Smooth rise (~1â€“1.6s for 0â†’90), not as slow as before.
        final step = math.max(3.5, math.min(10.0, gap * 0.28));
        next = current + step;
        if (next > targetAccuracy) next = targetAccuracy;
      } else {
        final step = math.max(3.0, math.min(8.0, (-gap) * 0.24));
        next = current - step;
        if (next < targetAccuracy) next = targetAccuracy;
      }

      if ((next - current).abs() < 0.05) {
        if (current != next) _displayedAccuracy.value = next;
        _syncLowAccuracyCoach(_displayedAccuracy.value);
        return;
      }
      _displayedAccuracy.value = next;
      _syncLowAccuracyCoach(next);
    });
  }

  Future<Map<String, dynamic>> yourApiFunction(
      Map<String, dynamic> payload) async {
    String apiUrl = '${EnvConfig.baseUrl}/yoga_review_main';

    try {
      final dio = Dio();
      final response = await dio.post(
        apiUrl,
        data: jsonEncode(payload),
        options: Options(
          headers: {
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return response.data;
      } else {
        throw Exception('Failed to load data: ${response.statusMessage}');
      }
    } catch (e) {
      throw Exception('Failed to connect to the server: $e');
    }
  }

  void _monitorInternetConnection() {
    Connectivity().checkConnectivity().then((ConnectivityResult result) {
      if (!mounted) return;
      setState(() {
        _connectivityResult = result;
      });
      _checkInternetSpeed();
    });
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((ConnectivityResult result) {
      if (!mounted) return;
      setState(() {
        _connectivityResult = result;
      });
      _checkInternetSpeed();
    });
  }

  Future<void> _checkInternetSpeed() async {
    try {
      final stopwatch = Stopwatch()..start();
      await Dio().get(
        'https://www.google.com',
        options: Options(sendTimeout: const Duration(milliseconds: 3000)),
      );
      stopwatch.stop();
      if (!mounted) return;
      setState(() {
        _isInternetFast = stopwatch.elapsedMilliseconds < 200;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInternetFast = false;
      });
    }
  }

  Widget _buildWiFiIndicator() {
    IconData iconData = Icons.wifi_off;
    Color iconColor = AppColors.red;

    if (_connectivityResult == ConnectivityResult.mobile ||
        _connectivityResult == ConnectivityResult.wifi) {
      iconData = _isInternetFast ? Icons.wifi : Icons.wifi_rounded;
      iconColor = _isInternetFast ? AppColors.orange : AppColors.green;
    }

    return Positioned(
      top: 250,
      left: 10,
      child: Icon(iconData, color: iconColor, size: 26),
    );
  }

  Future<void> _initialize() async {
    setState(() {
      _cameraInitInProgress = true;
      _cameraStartHadError = false;
      _cameraInitErrorTitle = null;
      _cameraInitErrorSubtitle = null;
    });

    try {
      final status = await Permission.camera.request();
      if (!mounted) return;
      if (!status.isGranted) {
        setState(() {
          _cameraInitInProgress = false;
          _cameraStartHadError = true;
          _cameraInitErrorTitle = 'Camera permission required';
          _cameraInitErrorSubtitle =
              'Allow camera access in settings, then tap Retry.';
        });
        return;
      }

      await AndroidCameraTuning.ensureInitialized();

      if (_cameras.isEmpty) {
        _cameras = await availableCameras().timeout(
          const Duration(seconds: 5),
          onTimeout: () => <CameraDescription>[],
        );
        if (!mounted) return;
      }

      if (_cameras.isEmpty) {
        setState(() {
          _cameraInitInProgress = false;
          _cameraStartHadError = true;
          _cameraInitErrorTitle = 'No camera found';
          _cameraInitErrorSubtitle = 'Check device cameras and permissions.';
        });
        return;
      }

      _cameraIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == widget.initialCameraLensDirection,
      );
      if (_cameraIndex == -1) {
        _cameraIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
        );
      }
      if (_cameraIndex == -1) {
        _cameraIndex = 0;
      }

      await _startLiveFeed().timeout(
        const Duration(seconds: 22),
        onTimeout: () => throw TimeoutException('Camera start timed out'),
      );
    } catch (e) {
      debugPrint('Camera initialization failed: $e');
      if (mounted && !_isDisposed) {
        setState(() {
          _cameraStartHadError = true;
          _cameraInitErrorTitle = 'Camera unavailable';
          _cameraInitErrorSubtitle =
              'Something went wrong while opening the camera. Tap Retry.';
        });
      }
    } finally {
      if (mounted && !_isDisposed) {
        setState(() {
          _cameraInitInProgress = false;
        });
      }
    }
  }

  Future<void> _teardownAudio() {
    if (_audioDisposed) {
      return _audioSerial;
    }
    _audioDisposed = true;

    final future = _audioSerial.then((_) async {
      try {
        await _intervalAudioPlayer.stop().timeout(
          const Duration(milliseconds: 800),
          onTimeout: () {},
        );
      } catch (_) {}
      try {
        await _audioPlayer.stop().timeout(
          const Duration(milliseconds: 800),
          onTimeout: () {},
        );
      } catch (_) {}
      try {
        await _intervalAudioPlayer.dispose().timeout(
          const Duration(milliseconds: 800),
          onTimeout: () {},
        );
      } catch (_) {}
      try {
        await _audioPlayer.dispose().timeout(
          const Duration(milliseconds: 800),
          onTimeout: () {},
        );
      } catch (_) {}
    });

    _audioSerial = future.catchError((_) {});
    return future;
  }

  void _cleanup() {
    Calculation.onAfterPoseEvaluated = null;
    _isDisposed = true;
    _exitingSession = true;
    _ingestCameraFrames = false;
    _isStreaming = false;
    YogaCameraSession.resetQueue();

    WidgetsBinding.instance.removeObserver(this);

    _timer?.cancel();
    accuracyTimer?.cancel();
    _endCoachOverlay();
    _cameraSwitchEnableTimer?.cancel();
    _autoAdvanceTimer?.cancel();
    _wristCheckTimer?.cancel();
    _mlWarmupFallbackTimer?.cancel();
    _cameraStartSlowTimer?.cancel();
    _connectivitySubscription?.cancel();

    WakelockPlus.disable();

    unawaited(_teardownAudio());
    unawaited(_stopSequenceTts());
    _sequenceTts = null;
    if (!_isNavigatingBack) {
      unawaited(
        _enqueueCameraOp(
          () => _stopLiveFeedCore(submitSessionData: false),
        ),
      );
    }

    _cameraSwitchAnimController.dispose();
    _reviewController.dispose();
    _animationController.dispose();
    _lowAccuracyCoachVisible.dispose();
    _displayedAccuracy.dispose();
  }

  /// Leave the screen immediately; finish camera teardown in the background.
  Future<void> _handleExitCamera() async {
    if (_isNavigatingBack) return;
    _isNavigatingBack = true;
    _exitingSession = true;
    _ingestCameraFrames = false;

    accuracyTimer?.cancel();
    _timer?.cancel();
    _autoAdvanceTimer?.cancel();
    _wristCheckTimer?.cancel();
    _mlWarmupFallbackTimer?.cancel();

    try {
      await _teardownAudio().timeout(const Duration(milliseconds: 1200));
    } catch (_) {}

    final camera = _controller;
    _controller = null;

    if (mounted) {
      unawaited(_finalizeExitSession(camera: camera));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _popAfterCameraExit();
      });
      return;
    }

    await _finalizeExitSession(camera: camera);
  }

  Future<void> _finalizeExitSession({CameraController? camera}) async {
    try {
      await _saveProgressBeforeExit().timeout(const Duration(seconds: 2));
    } catch (_) {}

    try {
      await _submitCurrentYogaData();
    } catch (_) {}

    if (camera != null) {
      await _releaseCameraHardware(camera, detachPreviewFirst: false);
    }
  }

  void _popAfterCameraExit() {
    if (widget.routineId != null) {
      // Directly pop all the way back to the routine cards page,
      // skipping YogaDetailPage and the loader entirely.
      // The underlying routine page is already subscribed to RouteAware,
      // so didPopNext() will fire immediately and refresh all progress % /
      // card states automatically without requiring the user to pull-to-refresh.
      final navigator = Navigator.of(context);
      navigator.popUntil((route) {
        final name = route.settings.name;
        return name == kRoutineDetailEnhancedRouteName ||
            name == kTodayRoutineDetailRouteName;
      });
      return;
    }
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    if (rootNavigator.canPop()) {
      rootNavigator.pop(<String, dynamic>{'refresh': true});
    }
  }

  /// Tear down camera after full routine completion, then home + routine picker.
  Future<void> _leaveAfterRoutineComplete() async {
    if (_isNavigatingBack) return;
    _isNavigatingBack = true;
    _exitingSession = true;
    _ingestCameraFrames = false;

    accuracyTimer?.cancel();
    _timer?.cancel();
    _autoAdvanceTimer?.cancel();
    _wristCheckTimer?.cancel();

    try {
      await _teardownAudio().timeout(const Duration(milliseconds: 1200));
    } catch (_) {}

    final camera = _controller;
    _controller = null;
    try {
      await _finalizeExitSession(camera: camera);
    } catch (_) {}

    await navigateHomeAndOpenRoutineSelect();
  }

  /// No server write on camera open — activity is logged on exit or completion.
  Future<void> _trackYogaSessionOpened() async {}

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_exitingSession || _isDisposed) return;

    switch (state) {
      case AppLifecycleState.inactive:
        // Brief overlays (FCM, dialogs) â€” pause ML only; keep camera open.
        _ingestCameraFrames = false;
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (_pausedForLifecycle) return;
        _pausedForLifecycle = true;
        _ingestCameraFrames = false;
        _pauseAudio();
        unawaited(
          _enqueueCameraOp(() async {
            if (_exitingSession || _isDisposed) return;
            await _stopLiveFeedCore(submitSessionData: false);
          }),
        );
        break;
      case AppLifecycleState.resumed:
        _resumeAudio();
        if (_exitingSession || _isDisposed) return;
        if (_pausedForLifecycle) {
          _pausedForLifecycle = false;
          if (_controller == null ||
              !_canShowCameraPreview() ||
              !_isStreaming) {
            unawaited(_startLiveFeed());
          } else {
            _ingestCameraFrames = true;
          }
        } else {
          _ingestCameraFrames = true;
        }
        break;
      case AppLifecycleState.detached:
        _ingestCameraFrames = false;
        _isStreaming = false;
        unawaited(_teardownAudio());
        break;
    }
  }

  void _pauseAudio() {
    if (_audioDisposed) return;
    try {
      unawaited(_audioPlayer.pause());
      unawaited(_intervalAudioPlayer.pause());
    } catch (e) {
      debugPrint('Error pausing audio: $e');
    }
  }

  void _resumeAudio() {
    if (_exitingSession || _audioDisposed) return;
    try {
      if (!_audioPlayer.playing) {
        unawaited(_audioPlayer.play());
      }
    } catch (e) {
      debugPrint('Error resuming audio: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;
        await _handleExitCamera();
      },
      child: Scaffold(
        body: Stack(
          children: [
            _liveFeedBody(), // Live Camera Feed
            _buildWiFiIndicator(), // WiFi Status Indicator
          ],
        ),
      ),
    );
  }

  bool _hasNextYogaInRoutine() {
    return _currentYogaIndex < widget.allYogaNames.length - 1;
  }

  String? _nextYogaNameInRoutine() {
    if (!_hasNextYogaInRoutine()) return null;
    return widget.allYogaNames[_currentYogaIndex + 1];
  }

  Future<void> _handleSkipPoseTap() async {
    if (_isAdvancingYoga || _sequenceCompleteUiShown) return;

    if (YogaSequenceRuntime.isActiveSession) {
      await _skipCurrentSequenceStep();
      return;
    }

    if (!_hasNextYogaInRoutine()) return;

    final hideWarning = Globals.sharedPreferences.getBool(
          _kYogaSkipWarningHiddenPref,
        ) ??
        false;

    if (!hideWarning) {
      final confirmed = await _showSkipPoseWarningDialog();
      if (!confirmed || !mounted) return;
    }

    await _skipCurrentYoga();
  }

  int _sequenceTotalSteps() {
    return Calculation.sequenceSessionTotalSteps();
  }

  Future<void> _skipCurrentSequenceStep() async {
    if (!YogaSequenceRuntime.isActiveSession || _isAdvancingYoga) return;

    final step = Calculation.currentPoseIndex;
    final total = _sequenceTotalSteps();
    final isLast = step >= total - 1;

    YogaSequenceRuntime.recordSkippedStep(step);
    Calculation.syncSequenceStepRecorded(step);
    Calculation.resetSequenceHoldProgress();

    if (isLast) {
      await _onSequenceSessionComplete(skippedLastStep: true);
      return;
    }

    Calculation.jumpToSequenceStep(step + 1);
    _lastSequenceUiStep = -1;
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Skipped step ${step + 1} — ${YogaSequenceRuntime.config.stepTitle(step + 1)}',
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.primaryButtonColor,
        ),
      );
    }
  }

  Future<void> _onSequenceSessionComplete({bool skippedLastStep = false}) async {
    if (_sequenceCompleteUiShown) return;
    _sequenceCompleteUiShown = true;
    _cancelAutoAdvance();
    _hideBalloon();

    await _submitCurrentYogaData();

    if (!mounted) return;

    if (_hasNextYogaInRoutine()) {
      setState(() {
        _showNextYogaButton = true;
        _showBalloon = true;
        _showSwitchButton = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _showBalloon) _startWristCheck();
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            skippedLastStep
                ? 'Sequence finished (last step skipped)'
                : 'Sequence complete!',
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.green,
        ),
      );
    }
  }

  void _checkSequenceNaturalComplete() {
    if (_sequenceCompleteUiShown ||
        !YogaSequenceRuntime.isActiveSession ||
        !Calculation.isSequenceSessionFinished()) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_sequenceCompleteUiShown) {
        unawaited(_onSequenceSessionComplete());
      }
    });
  }

  Future<bool> _showSkipPoseWarningDialog() async {
    var dontShowAgain = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Skip this pose?',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your progress for this pose may be saved as incomplete. '
                    'You will move to the next pose in your routine.',
                    style: TextStyle(fontSize: 14, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    value: dontShowAgain,
                    onChanged: (v) {
                      setDialogState(() => dontShowAgain = v ?? false);
                    },
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      "Don't show this again",
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Stay'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (dontShowAgain) {
                      await Globals.sharedPreferences.setBool(
                        _kYogaSkipWarningHiddenPref,
                        true,
                      );
                    }
                    Navigator.of(dialogContext).pop(true);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryButtonColor,
                  ),
                  child: const Text('Skip pose'),
                ),
              ],
            );
          },
        );
      },
    );

    return result == true;
  }

  // Navigate to the Next Yoga Pose (set-based)
  // skipCheck: true bypasses hold-time guard (advance zone / wrist)
  Future<void> _goToNextYoga({bool skipCheck = false}) async {
    if (_isAdvancingYoga) {
      return;
    }

    _isAdvancingYoga = true;
    _cancelAutoAdvance();
    _hideBalloon();

    try {
      if (_sequenceCompleteUiShown) {
        final hasMoreYogas = _hasNextYogaInRoutine();
        if (hasMoreYogas) {
          final nextIndex = _currentYogaIndex + 1;
          _currentYogaIndex = nextIndex;
          _sequenceCompleteUiShown = false;
          await _switchToYoga(
            widget.allYogaNames[nextIndex],
            stayInCamera: true,
          );
        } else {
          _showRoutineCompleteDialog();
        }
        return;
      }

      // Check hold time (not elapsed time) for set completion
      final int currentHoldTime = Calculation.timer.elapsed.inSeconds;

      if (!skipCheck &&
          !YogaSequenceRuntime.isActiveSession &&
          (currentHoldTime < _requiredSeconds ||
              Calculation.maxAccuracy < 65)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Hold the pose correctly for $_requiredSeconds seconds with 65%+ accuracy'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.orange,
          ),
        );
        return;
      }

      // Check if all sets are completed for current yoga
      if (_currentSet < _totalSets) {
        // Capture values BEFORE any async operations (timer keeps running during API calls)
        final int capturedHoldTime = currentHoldTime;
        final int capturedElapsedTime = _elapsedseconds;
        final int capturedAccuracy = Calculation.maxAccuracy;

        // Save data with "exceeded" status when clicking Next Set button
        // Pass captured values to avoid timer drift during async operations
        await _markSetCompleteWithStatus(
          'exceeded',
          capturedHoldTime: capturedHoldTime,
          capturedElapsedTime: capturedElapsedTime,
          capturedAccuracy: capturedAccuracy,
        );

        // Accumulate captured values (not live timer values) before resetting
        _cumulativeHoldTime += capturedHoldTime;
        _cumulativeElapsedTime += capturedElapsedTime;
        if (capturedAccuracy > _maxAccuracyAcrossSets) {
          _maxAccuracyAcrossSets = capturedAccuracy;
        }

        // Move to next set
        setState(() {
          _currentSet++;
          _elapsedseconds = 0;
          _showSwitchButton = false;
          _displayedAccuracy.value = 0;
        });
        Calculation.resetState(keepDartLogic: true);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Set $_currentSet of $_totalSets - Keep going!'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.green,
          ),
        );
        return;
      }

      final bool allSetsComplete = _currentSet >= _totalSets;
      final bool requiredTimeAchieved = currentHoldTime >= _requiredSeconds;

      if (allSetsComplete && (requiredTimeAchieved || skipCheck)) {
        final currentYogaName = widget.allYogaNames[_currentYogaIndex];
        _completedYogas.add(currentYogaName);

        // Capture values before async ops (timer keeps running)
        final int capturedHoldTime = currentHoldTime;
        final int capturedElapsedTime = _elapsedseconds;
        final int capturedAccuracy = Calculation.maxAccuracy;

        // Accumulate last set into cumulative totals
        _cumulativeHoldTime += capturedHoldTime;
        _cumulativeElapsedTime += capturedElapsedTime;
        if (capturedAccuracy > _maxAccuracyAcrossSets) {
          _maxAccuracyAcrossSets = capturedAccuracy;
        }
        _lastSetAlreadyAccumulated = true; // prevent _stopLiveFeed double-count

        // Save final set to /routine_progress/mark (was missing for the last set)
        await _markSetCompleteWithStatus(
          'exceeded',
          capturedHoldTime: capturedHoldTime,
          capturedElapsedTime: capturedElapsedTime,
          capturedAccuracy: capturedAccuracy,
        );

        // Submit cumulative session data to /yoga_data_main
        await _submitCurrentYogaData();
      }

      // Check if there are more yogas
      final bool hasMoreYogas =
          _currentYogaIndex < widget.allYogaNames.length - 1;

      if (hasMoreYogas) {
        // Advance index before switch; _switchToYoga does not update _currentYogaIndex.
        final nextIndex = _currentYogaIndex + 1;
        final nextYogaName = widget.allYogaNames[nextIndex];
        _currentYogaIndex = nextIndex;
        await _switchToYoga(nextYogaName, stayInCamera: true);
      } else {
        // All yogas completed!
        _showRoutineCompleteDialog();
      }
    } finally {
      _isAdvancingYoga = false;
    }
  }

  /// Switch to the next pose without leaving the camera (skip or advance).
  Future<void> _advanceToNextYogaInCamera({bool skipped = false}) async {
    if (_isAdvancingYoga || !_hasNextYogaInRoutine()) return;

    _isAdvancingYoga = true;
    _cancelAutoAdvance();
    _hideBalloon();

    try {
      if (skipped) {
        await _markSetCompleteWithStatus('skipped');
    await _submitCurrentYogaData();
      }

      final nextIndex = _currentYogaIndex + 1;
    if (nextIndex >= widget.allYogaNames.length) {
        if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This is the last yoga in the routine'),
          duration: Duration(seconds: 2),
        ),
      );
        }
      return;
    }

    _currentYogaIndex = nextIndex;
    final nextYogaName = widget.allYogaNames[_currentYogaIndex];
      await _switchToYoga(nextYogaName, stayInCamera: true);

      if (skipped && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Skipped — now on $nextYogaName'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.primaryButtonColor,
          ),
        );
      }
    } finally {
      _isAdvancingYoga = false;
    }
  }

  Future<void> _skipCurrentYoga() async {
    await _advanceToNextYogaInCamera(skipped: true);
  }

  /// Clears in-memory cache and fetches [convert_code_yoga] again from the API.
  Future<bool> _loadFreshYogaLogicCode(int yogaCodeId) async {
    final calcCtrl = Get.find<CalculationController>();
    calcCtrl.clearCacheFor(yogaCodeId: yogaCodeId);
    final logicResult = await calcCtrl.getYogaLogicCode(
      yogaCodeId: yogaCodeId,
      forceRefresh: true,
    );
    final code = logicResult?['dartLogicCode'];
    if (code == null || code.isEmpty) {
      return false;
    }
    await Calculation.preloadLogicAsync(
      dartLogicCode: code,
      expectedHash: logicResult?['expectedHash'] ?? '',
    );
    return true;
  }

  Future<void> _showYogaCodeFailureDialog(String yogaDisplayName) async {
    if (!mounted) return;
    final hasNext = _currentYogaIndex < widget.allYogaNames.length - 1;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.error_outline_rounded, color: AppColors.orange),
              SizedBox(width: 10),
              Expanded(child: Text('Something went wrong')),
            ],
          ),
          content: Text(
            'We could not load the AI pose logic for "$yogaDisplayName". '
            'This yoga may be unavailable right now.',
          ),
          actions: [
            if (hasNext)
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _skipToNextYogaAfterCodeFailure();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                ),
                child: const Text('Skip to next yoga'),
              )
            else
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _showRoutineCompleteDialog();
                },
                child: const Text('Finish routine'),
              ),
          ],
        );
      },
    );
  }

  /// After a failed code load, try each following pose until one loads or routine ends.
  Future<void> _skipToNextYogaAfterCodeFailure({int depth = 0}) async {
    if (!mounted || depth > 20) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Could not load remaining yoga poses. Please try again later.'),
            backgroundColor: AppColors.redAccent,
          ),
        );
      }
      return;
    }

    while (_currentYogaIndex < widget.allYogaNames.length - 1) {
      _currentYogaIndex++;
      final nextName = widget.allYogaNames[_currentYogaIndex];
      final ok = await _switchToYoga(
        nextName,
        stayInCamera: true,
        showDialogOnFailure: false,
      );
      if (ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Now on $nextName'),
              duration: const Duration(seconds: 2),
              backgroundColor: AppColors.primaryButtonColor,
            ),
          );
        }
        return;
      }
    }

    if (mounted) {
      _showRoutineCompleteDialog();
    }
  }

  // Show routine complete dialog
  void _showRoutineCompleteDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.green, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Routine completed successfully',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Great work! You finished every pose in this routine.',
              style: TextStyle(fontSize: 15, height: 1.4),
            ),
            const SizedBox(height: 12),
            Text(
              '${widget.allYogaNames.length} poses \u00D7 $_totalSets sets',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Next, choose which routine you want to practice on the home screen.',
              style: TextStyle(fontSize: 13, color: AppColors.grey600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              setState(() {
                _completedYogas.clear();
                _currentYogaIndex = 0;
                _currentSet = 1;
              });
              _switchToYoga(widget.allYogaNames[0]);
            },
            child: const Text('Practice again'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              unawaited(_leaveAfterRoutineComplete());
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
            ),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  // Helper method to save progress before exiting camera view
  Future<void> _saveProgressBeforeExit() async {
    // Capture values IMMEDIATELY to avoid timer drift
    final int currentHoldTime = Calculation.timer.elapsed.inSeconds;
    final int currentElapsedTime = _elapsedseconds;
    final int currentAccuracy = Calculation.maxAccuracy;

    if (currentHoldTime >= 5 && widget.routineId != null) {
      // Save with 'exceeded' status when user manually exits
      // Pass captured values to avoid timer drift during async operations
      await _markSetCompleteWithStatus(
        'exceeded',
        capturedHoldTime: currentHoldTime,
        capturedElapsedTime: currentElapsedTime,
        capturedAccuracy: currentAccuracy,
      );

      // Accumulate last set values NOW so _stopLiveFeed doesn't add them again
      _cumulativeHoldTime += currentHoldTime;
      _cumulativeElapsedTime += currentElapsedTime;
      if (currentAccuracy > _maxAccuracyAcrossSets) {
        _maxAccuracyAcrossSets = currentAccuracy;
      }
      _lastSetAlreadyAccumulated =
          true; // Mark that we've already counted this set
    }
  }

  // Navigate to the Previous Yoga Pose
  Future<void> _goToPreviousYoga() async {
    // If in middle of sets, go to previous set
    if (_currentSet > 1) {
      setState(() {
        _currentSet--;
        _elapsedseconds = 0;
        _lastPlayedInterval = 0;
        _showSwitchButton = false;
        _displayedAccuracy.value = 0;
      });
      Calculation.resetState(keepDartLogic: true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Set $_currentSet of $_totalSets'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.blue,
        ),
      );
      return;
    }

    // Go to previous yoga
    if (_currentYogaIndex <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This is the first yoga in the routine'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Capture values BEFORE any async operations to avoid timer drift
    final int capturedHoldTime = Calculation.timer.elapsed.inSeconds;
    final int capturedElapsedTime = _elapsedseconds;
    final int capturedAccuracy = Calculation.maxAccuracy;

    // Submit current yoga data before going back with "exceeded" status
    await _markSetCompleteWithStatus(
      'exceeded',
      capturedHoldTime: capturedHoldTime,
      capturedElapsedTime: capturedElapsedTime,
      capturedAccuracy: capturedAccuracy,
    );

    _currentYogaIndex--;
    // Remove from completed if going back
    _completedYogas.remove(widget.allYogaNames[_currentYogaIndex]);
    await _switchToYoga(widget.allYogaNames[_currentYogaIndex]);
  }

  // Submit current yoga session data
  Future<void> _submitCurrentYogaData() async {
    try {
      final userId = resolveYogaActivityUserId();
      if (userId.isEmpty) {
        return;
      }

      // Use cumulative totals if last set was already accumulated, else add current
      final int totalTime = _lastSetAlreadyAccumulated
          ? _cumulativeElapsedTime
          : _cumulativeElapsedTime + _elapsedseconds;
      final int holdTime = _lastSetAlreadyAccumulated
          ? _cumulativeHoldTime
          : _cumulativeHoldTime + Calculation.timer.elapsed.inSeconds;
      final int peakAccuracy = _lastSetAlreadyAccumulated
          ? _maxAccuracyAcrossSets
          : (Calculation.maxAccuracy > _maxAccuracyAcrossSets
              ? Calculation.maxAccuracy
              : _maxAccuracyAcrossSets);
      final int accuracy = math.max(peakAccuracy, Calculation.maxAccuracy);

      if (_sessionActivitySubmitted) {
        debugPrint('Skipping duplicate yoga activity submit (already logged)');
        return;
      }

      // Calculate calories
      double weight = Globals.sharedPreferences.getDouble('weight') ?? 70.0;
      double metValue = widget.exercise_metValue;
      double calories = (metValue * weight * holdTime) / 3600;

      final seqFields = _sequenceActivityFields();
      final bool isSequenceSubmit = seqFields.isNotEmpty;

      var submitTotalTime = totalTime;
      var submitHoldTime = holdTime;
      var submitAccuracy = accuracy;
      if (isSequenceSubmit) {
        submitHoldTime = YogaSequenceRuntime.sessionHoldSeconds();
        submitAccuracy = YogaSequenceRuntime.sessionAverageAccuracy();
        if (submitTotalTime < 1) {
          submitTotalTime = submitHoldTime > 0 ? submitHoldTime : _elapsedseconds;
        }
      } else if (submitHoldTime < 1 && submitAccuracy > 0) {
        submitHoldTime = math.max(
          1,
          Calculation.timer.elapsed.inSeconds,
        );
        calories = (metValue * weight * submitHoldTime) / 3600;
      }

      final bool hasMeaningfulStats = isSequenceSubmit ||
          submitHoldTime > 0 ||
          submitTotalTime > 0 ||
          submitAccuracy > 0;
      if (!hasMeaningfulStats) {
        return;
      }

      final yogaName = widget.allYogaNames[_currentYogaIndex];

      final camCtrl = Get.find<CameraViewController>();
      const String apiUrl = URIConstants.yogadata;
      final String date = TimezoneUtils.localDateString();

      final String localTs = TimezoneUtils.localTimestampString();

      final Map<String, dynamic> payload = {
        'user_id': userId,
        'date': date,
        'timezone': TimezoneUtils.deviceTz(),
        'timestamp': localTs,
        'client_local_time': localTs,
        'timestamp_is_local': true,
        if (_currentYogaId != null || widget.yogaId != null)
          'yoga_id': _currentYogaId ?? widget.yogaId,
        'yogaName': yogaName,
        'totalTime': submitTotalTime,
        'accuracy': submitAccuracy,
        'holdTime': submitHoldTime,
        'calories': isSequenceSubmit
            ? (widget.exercise_metValue *
                    (Globals.sharedPreferences.getDouble('weight') ?? 70.0) *
                    submitHoldTime) /
                3600
            : calories,
        ...seqFields,
      };

      final ok = await camCtrl.submitYogaData(apiUrl, payload);

      if (ok) {
        _sessionActivitySubmitted = true;
        YogaActivityRefresh.notifySessionSaved();
        if (Get.isRegistered<HomeController>()) {
          unawaited(HomeController.to.refreshOnHomeVisible(force: true));
        }
      } else {
        debugPrint('Failed to submit yoga data');
      }
    } catch (error) {
      debugPrint('Error submitting yoga data: $error');
    }
  }

  String _resolveInitialPoseImageUrl(String raw) {
    final path = raw.trim();
    if (path.isEmpty) return path;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$_kYogaImageBase${path.replaceFirst(RegExp(r'^/+'), '')}';
  }

  void _syncSequenceReferenceImage() {
    if (!YogaSequenceRuntime.isActiveSession) return;
    final idx = Calculation.currentPoseIndex;
    if (idx == _lastSequenceUiStep) return;
    _lastSequenceUiStep = idx;
    final url = YogaSequenceRuntime.config
        .imageUrlForStepIndex(idx, _kYogaImageBase);
    if (url != null && url.isNotEmpty) {
      _currentYogaImgPath = url;
      widget.yogaImgPathNotifier?.value = url;
    }
    unawaited(_speakSequenceStepName(idx));
  }

  Map<String, dynamic> _sequenceActivityFields() =>
      YogaSequenceRuntime.activityExtras();

  String _resolveYogaImageUrl(Map<String, dynamic>? yogaData) {
    final raw = yogaData?['imagePath'] ??
        yogaData?['image_url'] ??
        yogaData?['image_path'];
    final path = raw?.toString().trim() ?? '';
    if (path.isEmpty) return _currentYogaImgPath;
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return '$_kYogaImageBase${path.replaceFirst(RegExp(r'^/+'), '')}';
  }

  String _displayTitleFromYogaData(
    Map<String, dynamic>? yogaData,
    String fallbackName,
  ) {
    final title = yogaData?['title']?.toString().trim();
    if (title != null && title.isNotEmpty) return title;
    return fallbackName;
  }

  Widget _buildPoseReferenceImage({bool fullScreenCoach = false}) {
    final placeholder = Center(
      child: Icon(
        Icons.self_improvement_rounded,
        color: fullScreenCoach ? AppColors.grey600 : AppColors.white70,
        size: fullScreenCoach ? 72 : 48,
      ),
    );
    final url = _currentYogaImgPath.trim();
    if (url.isEmpty || !url.startsWith('http')) {
      return placeholder;
    }
    final image = Image.network(
      url,
      fit: BoxFit.contain,
      width: fullScreenCoach ? double.infinity : null,
      height: fullScreenCoach ? double.infinity : null,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Pose reference image failed: $error url=$url');
        return placeholder;
      },
    );
    if (fullScreenCoach) return image;
    return Opacity(opacity: 0.85, child: image);
  }

  // Switch to a specific yoga by name. Returns false if pose logic could not load.
  Future<bool> _switchToYoga(
    String yogaName, {
    bool stayInCamera = false,
    bool showDialogOnFailure = true,
  }) async {
    try {
      // Cancel any pending auto-advance before switching
      _autoAdvanceTimer?.cancel();
      _autoAdvanceTimer = null;
      _autoAdvanceCountdown = null;
      _wristCheckTimer?.cancel();
      _wristCheckTimer = null;
      _showBalloon = false;

      // Set switching flag to prevent duplicate data submission in dispose
      _isSwitchingCamera = true;

      // Reset runtime pose state (fresh logic loaded below).
      Calculation.resetState();

      int? prefetchYogaCodeId;

      // Reset cumulative tracking for new yoga
      _cumulativeHoldTime = 0;
      _cumulativeElapsedTime = 0;
      _maxAccuracyAcrossSets = 0;
      _lastSetAlreadyAccumulated = false; // Reset flag for new yoga
      _sessionActivitySubmitted = false;
      _lastSpokenSequenceStep = -1;
      _lastSequenceUiStep = -1;
      _endCoachOverlay(stopTts: true);
      _coachInLowBand = false;

      // Fetch yoga details to get ID and MET value
      _currentYogaId = null;
      final apiService = Get.find<CameraApiService>();
      final yogaData = await apiService.getYogaDetailsByName(yogaName);

      int? newYogaId;
      double newMetValue = widget.exercise_metValue;

      if (yogaData != null) {
        newYogaId = yogaData['yoga_code_id'] as int? ??
            yogaData['id'] as int?;
        if (newYogaId != null) {
          _currentYogaId = newYogaId;
          prefetchYogaCodeId = newYogaId;
        }
        final metValueFromApi = yogaData['met_value'] ?? yogaData['metValue'];
        newMetValue =
            metValueFromApi is num ? metValueFromApi.toDouble() : newMetValue;

        YogaSequenceRuntime.configure(
          YogaSequenceConfig.fromYogaMap(yogaData),
        );
        YogaSequenceRuntime.setCoverImagePathForActivity(
          _resolveYogaImageUrl(yogaData),
        );
        _lastSequenceUiStep = -1;
        unawaited(_initSequenceTts());
      } else {
        YogaSequenceRuntime.configure(const YogaSequenceConfig(isSequence: false));
        _lastSequenceUiStep = -1;
        unawaited(_stopSequenceTts());
        _sequenceTts = null;
      }

      final displayTitle = _displayTitleFromYogaData(yogaData, yogaName);

      if (prefetchYogaCodeId == null ||
          !await _loadFreshYogaLogicCode(prefetchYogaCodeId)) {
        debugPrint(
          'No dart logic for yogaCodeId=$prefetchYogaCodeId ($displayTitle)',
        );
        if (stayInCamera && showDialogOnFailure && mounted) {
          await _showYogaCodeFailureDialog(displayTitle);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not load yoga logic for $displayTitle'),
              backgroundColor: AppColors.redAccent,
            ),
          );
        }
        return false;
      }

      if (stayInCamera) {
        final newImgPath = _resolveYogaImageUrl(yogaData);

        widget.yogaNameNotifier?.value = displayTitle;
        widget.yogaCodeIdNotifier?.value = newYogaId;
        widget.yogaImgPathNotifier?.value = newImgPath;

        setState(() {
          _currentYogaName = displayTitle;
          _currentYogaImgPath = newImgPath;
          _currentSet = 1;
          _elapsedseconds = 0;
          _lastPlayedInterval = 0;
          _showSwitchButton = false;
          _showNextYogaButton = false;
          _sequenceCompleteUiShown = false;
          _displayedAccuracy.value = 0;
          _yogaSwitchCooldown = true;
        });

        // Reset timer properly
        _resetStateVariables();

        // Lift cooldown after 3 seconds so buttons can't appear immediately
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) setState(() => _yogaSwitchCooldown = false);
        });

        if (mounted) {
          setState(() => _changingCameraLens = true);
        }

        // Cold restart: release camera fully, then open fresh for the new yoga.
        try {
          await _coldRestartCameraSession();
        } catch (e, st) {
          debugPrint('Camera restart after yoga switch failed: $e\n$st');
        }

        debugPrint(
          'Switched to yoga: $displayTitle (index: $_currentYogaIndex), img: $newImgPath',
        );

        if (!mounted) return false;
        unawaited(_trackYogaSessionOpened());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Starting: $displayTitle'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.green,
          ),
        );
        return true;
      } else {
        // Original behavior - navigate to detail page
        setState(() {
          _currentSet = 1;
          _elapsedseconds = 0;
          _lastPlayedInterval = 0;
          _showSwitchButton = false;
          _showNextYogaButton = false;
          _displayedAccuracy.value = 0;
        });

        await _stopLiveFeed();

        if (!mounted) return false;

        final navigationParams = {
          'yogaName': yogaName,
          'yogaId': newYogaId ?? widget.yogaId,
          'metValue': newMetValue,
        };

        int count = 0;
        Navigator.of(context).popUntil((_) => count++ >= 3);

        Future.delayed(const Duration(milliseconds: 500), () {
          Get.to(() => YogaDetailPage(
                yogaName: navigationParams['yogaName'] as String,
                allYogaNames: widget.allYogaNames,
                routineId: widget.routineId,
                yogaId: navigationParams['yogaId'] as int?,
                categoryId: widget.categoryId,
                sets: widget.sets,
                seconds: widget.seconds,
              ));
        });
        return true;
      }
    } catch (e) {
      debugPrint('Error switching yoga: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to switch yoga. Please try again.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) {
        setState(() {
      _isSwitchingCamera = false;
          _changingCameraLens = false;
          _mlWarmupFramesSkipped = _mlWarmupFrameCount;
        });
      } else {
        _isSwitchingCamera = false;
        _changingCameraLens = false;
      }
    }
  }

  /// Frosted full-area loader or error state while the camera controller is null.
  Widget _cameraDarkPlaceholder({
    required String title,
    String subtitle = '',
    IconData icon = Icons.camera_alt_outlined,
    bool showSpinner = true,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (showSpinner) {
      return YogaLoaderOverlay(
        scenario: YogaLoaderScenario.cameraStarting,
        headlineOverride: title,
        messageOverride: subtitle.isNotEmpty ? subtitle : null,
      );
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F2027),
            Color(0xFF203A43),
            Color(0xFF2C5364),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 52, color: AppColors.white.withValues(alpha: 0.88)),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                shadows: [
                  Shadow(
                    color: AppColors.black.withValues(alpha: 0.35),
                    offset: const Offset(0, 1),
                    blurRadius: 3,
                  ),
                ],
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.72),
                  fontSize: 14,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal600,
                  foregroundColor: AppColors.white,
                ),
                child: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _liveFeedBody() {
    if (_cameraInitInProgress) {
      return SizedBox.expand(
        child: _cameraDarkPlaceholder(
          title: 'Preparing camera',
          subtitle: 'Checking permission and device cameras...',
          icon: Icons.videocam_outlined,
        ),
      );
    }

    if (_cameraInitErrorTitle != null) {
      return SizedBox.expand(
        child: _cameraDarkPlaceholder(
          title: _cameraInitErrorTitle!,
          subtitle: _cameraInitErrorSubtitle ?? '',
          icon: Icons.error_outline,
          showSpinner: false,
          actionLabel: 'Retry',
          onAction: () => unawaited(_retryCameraFromScratch()),
        ),
      );
    }

    if (_cameras.isEmpty) {
      return SizedBox.expand(
        child: _cameraDarkPlaceholder(
          title: 'No camera found',
          subtitle: 'Check device cameras and permissions.',
          icon: Icons.no_photography_outlined,
          showSpinner: false,
          actionLabel: 'Retry',
          onAction: () => unawaited(_retryCameraFromScratch()),
        ),
      );
    }

    final controllerReady = _canShowCameraPreview();
    final isRestarting = _cameraFeedStarting ||
        ((_isSwitchingCamera || _changingCameraLens) && !controllerReady);

    if (!controllerReady && !isRestarting) {
      return SizedBox.expand(
        child: _cameraDarkPlaceholder(
          title:
              _cameraStartHadError ? 'Camera unavailable' : 'Starting camera',
          subtitle: _cameraStartHadError
              ? 'Tap Retry or leave and reopen this exercise.'
              : (_cameraStartTakingLong
                  ? 'Taking longer than usual. Tap Retry to reset the camera.'
                  : 'This may take a moment\u2026'),
          icon: _cameraStartHadError
              ? Icons.error_outline
              : Icons.videocam_outlined,
          showSpinner: !_cameraStartHadError && !_cameraStartTakingLong,
          actionLabel: (_cameraStartHadError || _cameraStartTakingLong)
              ? 'Retry'
              : null,
          onAction: (_cameraStartHadError || _cameraStartTakingLong)
              ? () => unawaited(_retryCameraFromScratch())
              : null,
        ),
      );
    }

    return ColoredBox(
      color: AppColors.black,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (controllerReady)
          CameraPreviewWidget(
              key: ValueKey(_controller.hashCode),
            controller: _controller,
              changingCameraLens: isRestarting,
            cameraSwitchAnimController: _cameraSwitchAnimController,
            ),
          if (controllerReady &&
              _mlWarmupFramesSkipped >= _mlWarmupFrameCount)
            _buildPoseOverlayLayer(),
          ValueListenableBuilder<bool>(
            valueListenable: _lowAccuracyCoachVisible,
            builder: (context, visible, _) {
              if (!visible) return const SizedBox.shrink();
              return Positioned.fill(
                child: IgnorePointer(
                  child: LowAccuracyCoachOverlay(
                    poseImage: _buildPoseReferenceImage(fullScreenCoach: true),
                  ),
                ),
              );
            },
          ),
          if (isRestarting)
            const Positioned.fill(
              child: YogaLoaderOverlay(
                scenario: YogaLoaderScenario.switchingCamera,
              ),
            ),
          if (_mlWarmupFramesSkipped < _mlWarmupFrameCount)
            const Positioned.fill(
              child: YogaLoaderOverlay(
                scenario: YogaLoaderScenario.poseEngine,
              ),
            ),
          Positioned(
            top: 70,
            left: 12,
            right: 12,
            child: _buildStatusWidget(),
          ),
          ReviewButtonWidget(
              onPressed: () => _openReviewModal(widget.exercise_title)),
          Positioned(
            bottom: 280,
            right: 16,
            child: YogaSequenceRuntime.isActiveSession
                ? ListenableBuilder(
                    listenable: Listenable.merge([
                      _displayedAccuracy,
                      Calculation.sequenceHoldProgressNotifier,
                    ]),
                    builder: (context, _) => _buildSequenceProgressWidget(
                      _displayedAccuracy.value,
                    ),
                  )
                : _buildTimerWidget(),
          ),
          Positioned(
            bottom: 90,
            left: 0,
            right: 0,
            child: Center(
              child: ValueListenableBuilder<double>(
                valueListenable: _displayedAccuracy,
                builder: (context, accuracy, _) {
                  final isSeq = YogaSequenceRuntime.isActiveSession;
                  return AccuracyGaugeWidget(
                    displayedAccuracy: accuracy,
                    showSkip: !_isAdvancingYoga &&
                        !_sequenceCompleteUiShown &&
                        (isSeq || _hasNextYogaInRoutine()),
                    onSkip: _handleSkipPoseTap,
                    skipLabel: isSeq ? 'Skip step' : 'Skip pose',
                  );
                },
              ),
            ),
          ),
          ..._buildYogaSwitchButtons(),
          SwitchCameraButton(
              isSwitching: _isSwitchingCamera,
              isDisabled: _isCameraSwitchDisabled,
              onPressed: () => unawaited(_switchCamera())),
          const Positioned(
            bottom: 24,
            left: 16,
            child: YogaEvalStatusDot(alignment: Alignment.bottomLeft),
          ),
        ],
      ),
    );
  }

  Widget _buildAccuracyWidgetWithIndicator() {
    _getAccuracy();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primaryColor.withValues(alpha: 0.3),
            AppColors.black90.withValues(alpha: 0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: AppColors.white.withValues(alpha: 0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Accuracy',
            style: TextStyle(
              color: AppColors.white70,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 90,
            width: 90,
            child: SfRadialGauge(
              animationDuration: 200,
              axes: <RadialAxis>[
                RadialAxis(
                  minimum: 0,
                  maximum: 100,
                  showLabels: false,
                  showTicks: false,
                  axisLineStyle: const AxisLineStyle(
                    thickness: 0.12,
                    thicknessUnit: GaugeSizeUnit.factor,
                  ),
                  pointers: <GaugePointer>[
                    NeedlePointer(
                      value: _displayedAccuracy.value,
                      needleColor: AppColors.black,
                      knobStyle: const KnobStyle(color: AppColors.primaryColor),
                      enableAnimation: true,
                      animationDuration: 200,
                    )
                  ],
                  ranges: <GaugeRange>[
                    GaugeRange(
                      startValue: 0,
                      endValue: 60,
                      color: AppColors.red,
                      startWidth: 0.12,
                      endWidth: 0.12,
                      sizeUnit: GaugeSizeUnit.factor,
                    ),
                    GaugeRange(
                      startValue: 60,
                      endValue: 80,
                      color: AppColors.orange,
                      startWidth: 0.12,
                      endWidth: 0.12,
                      sizeUnit: GaugeSizeUnit.factor,
                    ),
                    GaugeRange(
                      startValue: 80,
                      endValue: 100,
                      color: AppColors.green,
                      startWidth: 0.12,
                      endWidth: 0.12,
                      sizeUnit: GaugeSizeUnit.factor,
                    ),
                  ],
                  annotations: <GaugeAnnotation>[
                    GaugeAnnotation(
                      widget: Text(
                        '${_displayedAccuracy.value.round()}%',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.white,
                        ),
                      ),
                      angle: 90,
                      positionFactor: 0.6,
                    )
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _getAccuracy() {
    return Calculation.accuracy;
  }

  bool _meetsHoldAccuracyThreshold() {
    final displayed = _displayedAccuracy.value.round();
    final peak = Calculation.maxAccuracy;
    return math.max(displayed, peak) >= 65;
  }

  Widget _switchLiveCameraToggle() => Positioned(
        bottom: 8,
        right: 8,
        child: SizedBox(
          height: 50.0,
          width: 50.0,
          child: FloatingActionButton(
            heroTag: 'camera_switch_fab',
            onPressed: (_isSwitchingCamera || _isCameraSwitchDisabled)
                ? null
                : () => unawaited(_switchCamera()),
            backgroundColor: (_isSwitchingCamera || _isCameraSwitchDisabled)
                ? AppColors.grey
                : AppColors.black60,
            child: Icon(
              Platform.isIOS
                  ? Icons.flip_camera_ios_outlined
                  : Icons.flip_camera_android_outlined,
              size: 25,
              color: AppColors.white,
            ),
          ),
        ),
      );

  Widget _buildStatusWidget() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: MediaQuery.of(context).size.width - 24,
          child: AnimatedContainer(
            duration: const Duration(seconds: 1),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.teal700.withValues(alpha: 0.85),
                  AppColors.teal900.withValues(alpha: 0.9),
                ],
              ),
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.2),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.3),
                  blurRadius: 12,
                  spreadRadius: 2,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: _isNavigatingBack
                          ? null
                          : () => unawaited(_handleExitCamera()),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.white.withValues(alpha: 0.3),
                              AppColors.white.withValues(alpha: 0.25),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.white.withValues(alpha: 0.5),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.black.withValues(alpha: 0.3),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: AppColors.white,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentYogaName,
                            style: const TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              letterSpacing: 0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              YogaSequenceRuntime.isActiveSession
                                  ? YogaSequenceRuntime.config.stepTitle(
                                      Calculation.currentPoseIndex,
                                    )
                                  : 'Set $_currentSet',
                              style: TextStyle(
                                color: AppColors.white.withValues(alpha: 0.9),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.white.withValues(alpha: 0.0),
                        AppColors.white.withValues(alpha: 0.3),
                        AppColors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildExerciseDetails(),
              ],
            ),
          ),
        ),
        // Image positioned at the right bottom of the green container
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 85,
            height: 95,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.2),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.2),
                  blurRadius: 6,
                  spreadRadius: 0,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ColoredBox(
                color: AppColors.white,
                child: _buildPoseReferenceImage(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _switchCamera() async {
    if (_isSwitchingCamera || _exitingSession || _cameras.length < 2) return;

    final now = DateTime.now();
    if (_lastCameraSwitchAt != null &&
        now.difference(_lastCameraSwitchAt!) < _cameraSwitchCooldown) {
      return;
    }
    _lastCameraSwitchAt = now;

    _cameraSwitchEnableTimer?.cancel();
    if (mounted) {
    setState(() {
      _isSwitchingCamera = true;
      _changingCameraLens = true;
      _isCameraSwitchDisabled = true;
      Calculation.isAccuracyPaused = true;
        Calculation.resetAccuracySkipForCameraSwitch();
      });
    }

    try {
      await _enqueueCameraOp(() async {
        if (!mounted || _exitingSession) return;
        final currentLens = _cameras[_cameraIndex].lensDirection;
        final targetLens = currentLens == CameraLensDirection.front
            ? CameraLensDirection.back
            : CameraLensDirection.front;
        var targetIndex =
            _cameras.indexWhere((c) => c.lensDirection == targetLens);
        if (targetIndex == -1) {
          targetIndex = (_cameraIndex + 1) % _cameras.length;
        }
        _cameraIndex = targetIndex;
        widget.poseOverlayNotifier?.value = null;
        _mlProcessFrameCounter = 0;
        _poseFrameInFlight = false;

        await _stopLiveFeedCore(submitSessionData: false);
        if (_exitingSession || _isDisposed) return;

        await Future.delayed(AndroidCameraTuning.beforeNewControllerDelay);
        if (targetLens == CameraLensDirection.back) {
          await Future.delayed(AndroidCameraTuning.extraDelayWhenOpeningRearLens);
        }
        await _startLiveFeedCore(lensSwitch: false);
      });
    } catch (e, st) {
      debugPrint('Camera switch failed: $e\n$st');
      if (mounted) {
        setState(() => _cameraStartHadError = true);
      }
    } finally {
    if (mounted) {
      setState(() {
        _isSwitchingCamera = false;
        _changingCameraLens = false;
          _mlWarmupFramesSkipped = _mlWarmupFrameCount;
        Calculation.isAccuracyPaused = false;
          if (_canShowCameraPreview()) {
            _cameraStartHadError = false;
    }
        });
    _cameraSwitchEnableTimer?.cancel();
        _cameraSwitchEnableTimer = Timer(_cameraSwitchCooldown, () {
      if (mounted) {
            setState(() => _isCameraSwitchDisabled = false);
      }
    });
      }
    }
  }

  String _getFeedback() {
    return Calculation.res;
  }

  String _getTime() {
    return Calculation.timer.elapsed.inSeconds.toString();
  }

  String _getRemainingTime() {
    final remaining = _requiredSeconds - _elapsedseconds;
    return remaining > 0 ? remaining.toString() : '0';
  }

  Widget _buildSequenceProgressWidget(double accuracy) {
    final total = Calculation.totalSteps > 1
        ? Calculation.totalSteps
        : YogaSequenceRuntime.sessionTotalSteps;
    final completed = YogaSequenceRuntime.stepAccuracies.length;
    final progress =
        total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
    final holdingStep =
        Calculation.accuracy >= Calculation.sequenceGoodAccuracyMin;
    final holdProgress = Calculation.sequenceStepHoldProgress;
    final stepTitle = YogaSequenceRuntime.config
        .stepTitle(Calculation.currentPoseIndex);

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.darkTeal.withValues(alpha: 0.9),
            AppColors.teal900.withValues(alpha: 0.95),
          ],
        ),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 90,
            height: 90,
            child: CircularProgressIndicator(
              value: holdingStep ? holdProgress : progress,
              strokeWidth: 4,
              backgroundColor: AppColors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                holdingStep ? AppColors.orange : AppColors.green,
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                holdingStep
                    ? '${(YogaSequenceRuntime.secondsPerStepHold * (1 - holdProgress)).ceil()}s'
                    : '$completed/$total',
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Text(
                holdingStep ? 'hold' : '${accuracy.round()}%',
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              Text(
                stepTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.65),
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimerWidget() {
    final int holdTime = Calculation.timer.elapsed.inSeconds;
    final int remainingHoldTime = _requiredSeconds - holdTime;
    final double progress = (holdTime / _requiredSeconds).clamp(0.0, 1.0);

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.darkTeal.withValues(alpha: 0.9),
            AppColors.teal900.withValues(alpha: 0.95),
          ],
        ),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Progress ring
          SizedBox(
            width: 90,
            height: 90,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 4,
              backgroundColor: AppColors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                remainingHoldTime > 0 ? AppColors.orange : AppColors.green,
              ),
            ),
          ),
          // Timer content
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                remainingHoldTime > 0
                    ? Icons.timer_outlined
                    : Icons.check_circle,
                color:
                    remainingHoldTime > 0 ? AppColors.white : AppColors.green,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                remainingHoldTime > 0 ? '${remainingHoldTime}s' : 'Done',
                style: TextStyle(
                  color:
                      remainingHoldTime > 0 ? AppColors.white : AppColors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  letterSpacing: 0.5,
                ),
              ),
              if (remainingHoldTime > 0)
                Text(
                  'left',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Build yoga switching navigation buttons
  List<Widget> _buildYogaSwitchButtons() {
    final int currentHoldTime = Calculation.timer.elapsed.inSeconds;
    final bool isSetComplete =
        currentHoldTime >= _requiredSeconds && _meetsHoldAccuracyThreshold();
    final bool hasMoreSets = _currentSet < _totalSets;

    return [
      // Next button (only show for moving between sets, not between yogas)
      if (_showSwitchButton &&
          hasMoreSets &&
          !YogaSequenceRuntime.isActiveSession)
        Positioned(
          right: 16,
          bottom: 240,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            child: GestureDetector(
              onTap: () => _goToNextYoga(skipCheck: true),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isSetComplete
                        ? [
                            AppColors.green.withValues(alpha: 0.9),
                            AppColors.green.withValues(alpha: 1.0),
                          ]
                        : [
                            AppColors.orange.withValues(alpha: 0.9),
                            AppColors.orange.withValues(alpha: 1.0),
                          ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.4),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withValues(alpha: 0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.white,
                  size: 32,
                ),
              ),
            ),
          ),
        ),
      if (_showBalloon)
        Positioned(
          top: 260,
          right: 12,
          child: SizedBox(
            key: _balloonKey,
            child: _BalloonPopWidget(
              onPop: () {
                _hideBalloon();
                _goToNextYoga(skipCheck: true);
              },
            ),
          ),
        ),
      if (_showNextYogaButton)
        Positioned(
          bottom: 90,
          left: 0,
          right: 0,
          child: Center(
            child: ElevatedButton.icon(
              onPressed: () async {
                _hideBalloon();
                await _goToNextYoga(skipCheck: true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.green,
                foregroundColor: AppColors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 8,
                shadowColor: AppColors.black.withValues(alpha: 0.4),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 24),
              label: const Text(
                'Next Yoga',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      // Progress indicator with set info
    ];
  }

  String _getCurrentPose() {
    return Calculation.currentPose;
  }

  int _getValidPoses() {
    return Calculation.completedPoses;
  }

  Widget _buildExerciseDetails() {
    _checkSequenceNaturalComplete();
    _syncSequenceReferenceImage();
    feedback = _getFeedback();
    ValidPoses = _getValidPoses();
    currentPose = _getCurrentPose();
    accuracy1 = _getAccuracy().toDouble();

    // Check if holding beyond required time
    final int currentHoldTime = Calculation.timer.elapsed.inSeconds;
    final bool holdingBeyondRequired = currentHoldTime > _requiredSeconds;

    IconData feedbackIcon;

    if (YogaSequenceRuntime.isActiveSession) {
      feedbackIcon = Icons.linear_scale_rounded;
      final stepName = YogaSequenceRuntime.config
          .stepTitle(Calculation.currentPoseIndex);
      final stepLabel =
          'Step ${Calculation.currentPoseIndex + 1} of ${Calculation.totalSteps}';
      final seqMin = Calculation.sequenceGoodAccuracyMin;
      if (accuracy1! >= seqMin) {
        feedback = 'Good';
        feedbackText = '$stepName · $stepLabel';
      } else if (accuracy1! >= (seqMin - 25)) {
        feedback = 'Approaching';
        feedbackText = '$stepName · Almost there';
      } else {
        feedback = 'Fix Position';
        feedbackText = '$stepName · Adjust posture';
      }
    } else {
      if (holdingBeyondRequired && accuracy1! >= 65) {
        // Special feedback when holding beyond required time with good accuracy
        feedback = 'Excellent';
        feedbackIcon = Icons.stars;
        feedbackText =
            '\u{1F31F} Holding strong! +${currentHoldTime - _requiredSeconds}s extra';
      } else if (accuracy1! >= 65) {
        feedback = 'Good';
        feedbackIcon = Icons.favorite;
        feedbackText = 'Great!';
      } else if (accuracy1! >= 45) {
        feedback = 'Approaching';
        feedbackIcon = Icons.self_improvement;
        feedbackText = 'Almost there';
      } else {
        feedback = 'Fix Position';
        feedbackIcon = Icons.sentiment_dissatisfied;
        feedbackText = 'Correct your posture';
      }

      // ---- Annotations from the generated yoga logic ----------------------
      // 'false' = the user is doing one of the configured wrong poses: show
      // that wrong pose's description instead of the generic message.
      // 'good'  = show the pose's good-pose description.
      // Anything else leaves the generic feedback above untouched.
      final String annotationType = Calculation.annotationType;
      final String annotationText = Calculation.annotation.trim();
      if (annotationType == 'false') {
        feedback = Calculation.annotationLabel.trim().isNotEmpty
            ? Calculation.annotationLabel.trim()
            : 'Fix Position';
        feedbackIcon = Icons.warning_amber_rounded;
        if (annotationText.isNotEmpty) feedbackText = annotationText;
      } else if (annotationType == 'good' && annotationText.isNotEmpty) {
        feedbackText = annotationText;
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (holdingBeyondRequired && accuracy1! >= 65
                    ? AppColors.purple
                    : accuracy1! >= 65
                        ? AppColors.green
                        : accuracy1! >= 45
                            ? AppColors.orange
                            : AppColors.red)
                .withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            feedbackIcon,
            color: holdingBeyondRequired && accuracy1! >= 65
                ? AppColors.purple
                : accuracy1! >= 65
                    ? AppColors.green
                    : accuracy1! >= 45
                        ? AppColors.orange
                        : AppColors.red,
            size: 22,
          ),
        ),
        const SizedBox(width: 12.0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                feedbackText,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  letterSpacing: 0.3,
                  fontFamilyFallback: kSymbolFontFallbacks,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                feedback,
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _startLiveFeed() => _enqueueCameraOp(() async {
        _cameraStartTakingLong = false;
        _cameraStartSlowTimer?.cancel();
        _cameraStartSlowTimer = Timer(const Duration(seconds: 10), () {
          if (!_exitingSession &&
              !_isDisposed &&
              !_canShowCameraPreview() &&
              mounted) {
            _safeSetState(() => _cameraStartTakingLong = true);
          }
        });
        _safeSetState(() => _cameraFeedStarting = true);
        try {
          await _startLiveFeedCore();
        } finally {
          _cameraStartSlowTimer?.cancel();
          _cameraStartTakingLong = false;
          _safeSetState(() => _cameraFeedStarting = false);
        }
      });

  Future<void> _stopLiveFeed() => _enqueueCameraOp(() => _stopLiveFeedCore());

  Future<void> _disposeControllerQuietly(CameraController controller) async {
    await _releaseCameraHardware(
      controller,
      detachPreviewFirst: false,
    );
  }

  Future<void> _disposePartialCameraAfterFailedStart() async {
    _ingestCameraFrames = false;
    final c = _controller;
    if (c == null) return;
    try {
      if (c.value.isStreamingImages) {
        await c.stopImageStream();
      }
    } catch (e) {
      debugPrint('stopImageStream during cleanup: $e');
    }
    await Future.delayed(AndroidCameraTuning.afterStopImageStreamDelay);
    await _detachAndDisposeCamera(c);
  }

  /// Android allows only one open camera. Release the old lens fully before opening
  /// the next one â€” initializing rear while front is still open causes a blank feed.
  Future<void> _releasePreviousCameraBeforeLensSwitch(
    CameraController previous,
  ) async {
    await _releaseCameraHardware(previous, detachPreviewFirst: true);
    await Future.delayed(AndroidCameraTuning.beforeNewControllerDelay);
  }

  Future<void> _startImageStreamWithRetry() async {
    if (_isDisposed || _exitingSession) {
      throw Exception('Cannot start image stream after dispose');
    }

    final attempts = AndroidCameraTuning.imageStreamRetryAttempts;
    for (var i = 0; i < attempts; i++) {
      final ctrl = _controller;
      if (ctrl == null || !ctrl.value.isInitialized) {
        throw Exception('Camera controller lost before image stream');
      }

      if (ctrl.value.isStreamingImages || _isStreaming) {
        try {
          await ctrl.stopImageStream().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          );
        } catch (e) {
          debugPrint('stopImageStream before restart: $e');
        }
        _isStreaming = false;
        await Future.delayed(AndroidCameraTuning.afterStopImageStreamDelay);
      }

      try {
        await ctrl.startImageStream(_processCameraImage).timeout(
              const Duration(seconds: 4),
              onTimeout: () => throw TimeoutException('Image stream timeout'),
            );
        _isStreaming = true;
        return;
      } on PlatformException catch (e, st) {
        _isStreaming = false;
        debugPrint(
            'startImageStream attempt ${i + 1}/$attempts failed: $e\n$st');
        if (i == attempts - 1) rethrow;
        await Future.delayed(const Duration(milliseconds: 320));
      }
    }
  }

  Future<void> _startLiveFeedCore({bool lensSwitch = false}) async {
    if (_exitingSession || _isDisposed) return;

    if (!lensSwitch &&
        _controller != null &&
        _controller!.value.isInitialized &&
        _isStreaming &&
        _ingestCameraFrames) {
      debugPrint('Camera already running â€” skipping duplicate start');
      return;
    }

    _ingestCameraFrames = false;
    _isStreaming = false;

    final CameraController? previous = lensSwitch ? _controller : null;

    if (!lensSwitch && _controller != null) {
      await _stopLiveFeedCore(submitSessionData: false);
      await Future.delayed(AndroidCameraTuning.beforeNewControllerDelay);
    }

    if (_exitingSession) return;

    if (lensSwitch && previous != null) {
      await _releasePreviousCameraBeforeLensSwitch(previous);
      if (_exitingSession) return;
    }

    CameraController? next;
    try {
      _cameraStartHadError = false;
      final camera = _cameras[_cameraIndex];
      final resolutionPreset =
          AndroidCameraTuning.resolutionForLens(camera.lensDirection);
      final imageFormatGroup = AndroidCameraTuning.imageFormatGroup;
      debugPrint(
        'Starting camera: ${camera.name} (index: $_cameraIndex, lens: ${camera.lensDirection}, lensSwitch: $lensSwitch, preset: $resolutionPreset, sdk: ${AndroidCameraTuning.sdkInt})',
      );

      next = CameraController(
        camera,
        resolutionPreset,
        enableAudio: false,
        imageFormatGroup: imageFormatGroup,
      );

      final initTimeout = lensSwitch && Platform.isAndroid
          ? const Duration(seconds: 12)
          : const Duration(seconds: 8);
      await next.initialize().timeout(
        initTimeout,
        onTimeout: () => throw TimeoutException('Camera initialization timeout'),
      );

      if (!mounted || _exitingSession || _isDisposed) {
        await _disposeControllerQuietly(next);
        return;
      }

      if (!next.value.isInitialized) {
        throw Exception('Camera controller not initialized');
      }

      try {
        await next.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } catch (e) {
        debugPrint('lockCaptureOrientation skipped: $e');
      }

      final isFirstStart = _controller == null;
      if (isFirstStart || lensSwitch) {
      try {
        await Future.wait([
            next.setFocusMode(FocusMode.auto),
            next.setExposureMode(ExposureMode.auto),
            next.setFlashMode(FlashMode.off),
        ]).timeout(
            const Duration(seconds: 3),
            onTimeout: () => <void>[],
        );
      } catch (e) {
        debugPrint('Error setting camera modes: $e');
      }

      try {
          await next.setZoomLevel(1.0);
      } catch (e) {
        debugPrint('setZoomLevel skipped: $e');
        }
      }

      if (Platform.isAndroid) {
        await Future.delayed(
          AndroidCameraTuning.afterInitializeBeforeImageStream,
        );
        if (camera.lensDirection == CameraLensDirection.back) {
          await Future.delayed(AndroidCameraTuning.extraDelayWhenOpeningRearLens);
        }
      }

      _mlWarmupFallbackTimer?.cancel();
      if (lensSwitch) {
        _mlWarmupFramesSkipped = _mlWarmupFrameCount;
      } else if (Calculation.logicPreloaded) {
        _mlWarmupFramesSkipped = _mlWarmupFrameCount;
      } else {
      _mlWarmupFramesSkipped = 0;
      }

      _controller = next;
      await _startImageStreamWithRetry();

      if (!_controller!.value.isStreamingImages) {
        throw Exception('Image stream failed to start');
      }

      _ingestCameraFrames = true;
      if (!lensSwitch && !Calculation.logicPreloaded) {
        _mlWarmupFallbackTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted && _mlWarmupFramesSkipped < _mlWarmupFrameCount) {
            _safeSetState(() => _mlWarmupFramesSkipped = _mlWarmupFrameCount);
        }
      });
      }

      _safeSetState(() {});

      debugPrint(
        'Camera started successfully (lens: ${camera.lensDirection}, streaming: ${_controller!.value.isStreamingImages})',
      );
      widget.onCameraFeedReady?.call();
      widget.onCameraLensDirectionChanged?.call(camera.lensDirection);
      unawaited(_trackYogaSessionOpened());

      if (_isCameraSwitchDisabled && _cameraSwitchEnableTimer == null) {
        _cameraSwitchEnableTimer = Timer(const Duration(seconds: 2), () {
          if (mounted) {
            setState(() => _isCameraSwitchDisabled = false);
          }
        });
      }

    } catch (e, st) {
      debugPrint('Error starting camera: $e\n$st');
      _cameraStartHadError = true;
      _ingestCameraFrames = false;
      if (next != null && next != _controller) {
        await _disposeControllerQuietly(next);
      } else {
      await _disposePartialCameraAfterFailedStart();
      }
      _safeSetState(() => _changingCameraLens = false);
    }
  }

  Future<void> _stopLiveFeedCore({bool submitSessionData = true}) async {
    _ingestCameraFrames = false;
    _isStreaming = false;
    _mlWarmupFallbackTimer?.cancel();
    _mlWarmupFallbackTimer = null;
    // CRITICAL: Capture values IMMEDIATELY at the start before any async operations
    // Timer continues running during dispose operations, causing drift
    final int snapshotHoldTime = Calculation.timer.elapsed.inSeconds;
    final int snapshotElapsedTime = _elapsedseconds;
    final int snapshotAccuracy = Calculation.maxAccuracy;

    final c = _controller;
    if (c != null) {
      try {
        // Only submit data if we're not switching the camera or exiting
        if (submitSessionData &&
            !_isSwitchingCamera &&
            !_exitingSession) {
          // Save data in session storage before disposal
          final String yogaName = (_currentYogaName.isNotEmpty)
              ? _currentYogaName
              : widget.allYogaNames[_currentYogaIndex];

          // Check if last set was already accumulated (e.g., via _saveProgressBeforeExit)
          // If so, don't add current set values again - they're already in cumulative
          int totalHoldTime;
          int totalElapsedTime;
          int maxAccuracy;

          if (_lastSetAlreadyAccumulated) {
            // Last set already counted - use cumulative values directly
            totalHoldTime = _cumulativeHoldTime;
            totalElapsedTime = _cumulativeElapsedTime;
            maxAccuracy = _maxAccuracyAcrossSets;
            debugPrint(
                'yoga_data_main: Using pre-accumulated values (last set already counted)');
          } else {
            // Add current set to cumulative
            totalHoldTime = _cumulativeHoldTime + snapshotHoldTime;
            totalElapsedTime = _cumulativeElapsedTime + snapshotElapsedTime;
            maxAccuracy = snapshotAccuracy > _maxAccuracyAcrossSets
                ? snapshotAccuracy
                : _maxAccuracyAcrossSets;
          }

          String userId = Globals.sharedPreferences.getString('user_id') ?? '';
          double weight = Globals.sharedPreferences.getDouble('weight') ??
              70.0; // Default to 70kg if not set

          // Retrieve MET value (Assume MET value is stored or passed)
          double metValue = widget.exercise_metValue;

          // Calculate Calories Burned using TOTAL hold time across all sets
          double caloriesBurned = (metValue * weight * totalHoldTime) / 3600;

          debugPrint(
              'yoga_data_main submission: totalHoldTime=$totalHoldTime (cumulative=$_cumulativeHoldTime, lastSetAlreadyAccumulated=$_lastSetAlreadyAccumulated)');
          debugPrint(
              'yoga_data_main submission: totalElapsedTime=$totalElapsedTime, maxAccuracy=$maxAccuracy');

          _sessionData = {
            'userId': userId,
            'yogaId': _currentYogaId ?? widget.yogaId,
            'yogaName': yogaName,
            'totalTime': totalElapsedTime,
            'accuracy': maxAccuracy,
            'holdTime': totalHoldTime,
            'calories': caloriesBurned,
            'localTimestamp': TimezoneUtils.localTimestampString(),
          };
        }

        debugPrint('Stopping camera (stream â†’ dispose)...');
        await _releaseCameraHardware(c, detachPreviewFirst: true);
        debugPrint('Camera controller released');

        // Additional delay when switching yoga / camera mid-session
        if (_isSwitchingCamera) {
          await Future.delayed(const Duration(milliseconds: 120));
        }

        if (submitSessionData &&
            !_isSwitchingCamera &&
            !_exitingSession &&
            _sessionData.isNotEmpty) {
          await _submitCurrentYogaData();
          _sessionData.clear();
        }
      } catch (e) {
        debugPrint("Error stopping live feed: $e");
      }
    }
  }

  Widget _buildPoseOverlayLayer() {
    final notifier = widget.poseOverlayNotifier;
    if (notifier != null) {
      return CameraAspectFrame(
        child: ValueListenableBuilder<CustomPaint?>(
          valueListenable: notifier,
          builder: (context, overlay, _) {
            if (overlay == null) return const SizedBox.shrink();
            return IgnorePointer(
              child: RepaintBoundary(
                child: SizedBox.expand(child: overlay),
              ),
            );
          },
              ),
            );
          }

    final overlay = widget.customPaint;
    if (overlay == null) return const SizedBox.shrink();
    return CameraAspectFrame(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: SizedBox.expand(child: overlay),
        ),
                ),
              );
            }

  void _processCameraImage(CameraImage image) {
    if (_isDisposed || _exitingSession) return;
    if (!_ingestCameraFrames || !_isStreaming) return;
    if (shouldSkipCameraImageForMl(image)) return;

    if (Calculation.isAccuracyPaused) return;
    if (_poseFrameInFlight) return;

    if (_mlWarmupFramesSkipped < _mlWarmupFrameCount) {
      _mlWarmupFramesSkipped++;
      if (_mlWarmupFramesSkipped >= _mlWarmupFrameCount) {
        _safeSetState(() {});
      }
      return;
    }

    _mlProcessFrameCounter++;
    if (_mlProcessFrameCounter % _effectiveMlStride != 0) return;

    final controller = _controller;
    if (controller == null || _cameras.isEmpty) return;

    final frame = cameraPoseFrameFromCameraImage(
      image: image,
      controller: controller,
      camera: _cameras[_cameraIndex],
      orientationMap: _orientations,
    );
    if (frame == null) return;

    _poseFrameInFlight = true;
    _poseInFlightSince = DateTime.now();
    final result = widget.onImage(frame);
    if (result is Future) {
      unawaited(
        result.whenComplete(() {
          _poseFrameInFlight = false;
          _poseInFlightSince = null;
        }),
      );
      } else {
      _poseFrameInFlight = false;
      _poseInFlightSince = null;
    }
  }

  final _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  void _cancelAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
    if (mounted) setState(() => _autoAdvanceCountdown = null);
  }

  void _hideBalloon() {
    _wristCheckTimer?.cancel();
    _wristCheckTimer = null;
    if (mounted) setState(() => _showBalloon = false);
  }

  void _startWristCheck() {
    _wristCheckTimer?.cancel();
    _wristCheckTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!_showBalloon || !mounted) return;
      final box = _balloonKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null) return;
      final pos = box.localToGlobal(Offset.zero);
      final balloonCenter = Offset(
        pos.dx + box.size.width / 2,
        pos.dy + box.size.height / 2,
      );
      final rw = Offset(
        Calculation.lastRightWristX.toDouble(),
        Calculation.lastRightWristY.toDouble(),
      );
      final lw = Offset(
        Calculation.lastLeftWristX.toDouble(),
        Calculation.lastLeftWristY.toDouble(),
      );
      final hasRight = rw.dx != 0 || rw.dy != 0;
      final hasLeft = lw.dx != 0 || lw.dy != 0;
      final distR = hasRight ? (balloonCenter - rw).distance : double.infinity;
      final distL = hasLeft ? (balloonCenter - lw).distance : double.infinity;
      if (distR < 70 || distL < 70) {
        _hideBalloon();
        _goToNextYoga(skipCheck: true);
      }
    });
  }

  void _startAutoAdvanceCountdown() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceCountdown = 5;
    _autoAdvanceTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _autoAdvanceCountdown = (_autoAdvanceCountdown ?? 1) - 1;
      });
      if ((_autoAdvanceCountdown ?? 0) <= 0) {
        t.cancel();
        _autoAdvanceTimer = null;
        _autoAdvanceCountdown = null;
        _goToNextYoga();
      }
    });
  }

  void _resetStateVariables() {
    feedback = "";
    feedbackText = "";
    accuracy1 = 0;
    _cancelAutoAdvance();
    _wristCheckTimer?.cancel();
    _wristCheckTimer = null;
    _showBalloon = false;
    _timer?.cancel(); // Cancel any existing timer
// Reset elapsed time
    _startTimer();

    // Add reset logic for specific exercises if necessary
    // Example:
    // if (widget.exercise_title == "Anandasana") {
    //   AnandasanaExerciseProcessor.accuracy = 0;
    //   AnandasanaExerciseProcessor.res = "";
    // }
  }

  void _startTimer() {
    _getTime(); // Ensure this function doesn't have any side effects that ignore the widget's lifecycle

    _timer?.cancel(); // Cancel previous timer if exists

    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted || _exitingSession || _audioDisposed) {
        timer.cancel();
        return;
      }

        var shouldStartWristCheck = false;
        setState(() {
          _elapsedseconds++;

          final int currentHoldTime = Calculation.timer.elapsed.inSeconds;

        if (!_exitingSession &&
            !_audioDisposed &&
            currentHoldTime % 10 == 0 &&
              currentHoldTime != _lastPlayedInterval &&
              currentHoldTime > 0) {
            _lastPlayedInterval = currentHoldTime;
          unawaited(_playIntervalAudio(currentHoldTime));
          }

          if (currentHoldTime >= _requiredSeconds &&
              _meetsHoldAccuracyThreshold() &&
              !_showSwitchButton &&
              !_yogaSwitchCooldown) {
            _showSwitchButton = true;

            if (_currentSet >= _totalSets && !_showNextYogaButton) {
              final bool hasMoreYogas =
                  _currentYogaIndex < widget.allYogaNames.length - 1;
              if (hasMoreYogas) {
                _showNextYogaButton = true;
                _showBalloon = true;
                shouldStartWristCheck = true;
              }
            }
          }
        });

        if (shouldStartWristCheck) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _showBalloon) _startWristCheck();
          });
      }
    });
  }

  // Mark the current set as complete in routine progress with specific status
  // Optional parameters allow passing pre-captured values to avoid timer drift during async operations
  Future<void> _markSetCompleteWithStatus(
    String status, {
    int? capturedHoldTime,
    int? capturedElapsedTime,
    int? capturedAccuracy,
  }) async {
    if (widget.routineId == null) {
      debugPrint(" Cannot save progress: routineId is null");
      return;
    }

    final String userId = Globals.sharedPreferences.getString('user_id') ?? '';
    if (userId.isEmpty) {
      debugPrint("Cannot save progress: userId is empty");
      return;
    }

    // Use pre-captured values if provided, otherwise read current values
    final int holdTime =
        capturedHoldTime ?? Calculation.timer.elapsed.inSeconds;
    final int elapsedTime = capturedElapsedTime ?? _elapsedseconds;
    final int accuracy = capturedAccuracy ?? Calculation.maxAccuracy;

    try {
      // Fetch current yoga ID if not set
      if (_currentYogaId == null) {
        final currentYogaName = widget.allYogaNames[_currentYogaIndex];
        debugPrint("Fetching yoga ID for: $currentYogaName");
        final apiService = Get.find<CameraApiService>();
        final yogaData = await apiService.getYogaDetailsByName(currentYogaName);
        if (yogaData != null) {
          _currentYogaId = yogaData['yoga_code_id'] as int? ??
              yogaData['id'] as int?;
          widget.yogaCodeIdNotifier?.value = _currentYogaId;
          debugPrint("Yoga ID found: $_currentYogaId");
        } else {
          debugPrint("Failed to fetch yoga data for: $currentYogaName");
        }
      }

      if (_currentYogaId == null) {
        debugPrint("Cannot save progress: yogaId is null");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save progress: Yoga ID not found'),
              backgroundColor: AppColors.red,
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      final camCtrl = Get.find<CameraViewController>();

      // Use the status parameter passed to this function
      // This allows caller to explicitly set status (e.g., 'exceeded' when user clicks Next/Back)
      String actualStatus = status;

      double weight = Globals.sharedPreferences.getDouble('weight') ?? 70.0;
      double metValue = widget.exercise_metValue;
      double caloriesBurned = (metValue * weight * holdTime) / 3600;

      debugPrint(" Saving routine progress:");
      debugPrint("   User: $userId");
      debugPrint("   Routine: ${widget.routineId}");
      debugPrint(
          "   Yoga: $_currentYogaId (${widget.allYogaNames[_currentYogaIndex]})");
      debugPrint("   Set: $_currentSet/$_totalSets");
      debugPrint(
          "   Hold Time: $holdTime/${_requiredSeconds}s (captured: ${capturedHoldTime != null})");
      debugPrint("   Elapsed Time: $elapsedTime");
      debugPrint("   Accuracy: $accuracy%");
      debugPrint("   Status: $actualStatus");

      // Mark this set completion in the routine progress with correct status
      final progressMarked = await camCtrl.markYogaInRoutine(
        userId: userId,
        routineId: widget.routineId!,
        yogaId: _currentYogaId!,
        categoryId: widget.categoryId,
        totalTime: elapsedTime,
        accuracy: accuracy.toDouble(),
        holdTime: holdTime,
        calories: caloriesBurned,
        requiredSets: _totalSets,
        achievedSets: _currentSet,
        requiredSeconds: _requiredSeconds,
        achievedSeconds: holdTime,
        routineCycle: 1,
        allowDuplicate: true, // Save each set as separate record
        completionStatus: actualStatus, // Use status parameter from caller
      );

      if (progressMarked) {
        debugPrint(" Progress saved successfully with status '$actualStatus'");
      } else {
        debugPrint(" Progress save returned false");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save progress to server'),
              backgroundColor: AppColors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint(" ERROR saving set data: $e");
      debugPrint("   Stack trace: ${StackTrace.current}");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving progress: ${e.toString()}'),
            backgroundColor: AppColors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // Mark the current set as complete in routine progress
  Future<void> _markSetComplete() async {
    if (widget.routineId == null) return;

    final String userId = Globals.sharedPreferences.getString('user_id') ?? '';
    if (userId.isEmpty) return;

    try {
      // Fetch current yoga ID if not set
      if (_currentYogaId == null) {
        final currentYogaName = widget.allYogaNames[_currentYogaIndex];
        final apiService = Get.find<CameraApiService>();
        final yogaData = await apiService.getYogaDetailsByName(currentYogaName);
        if (yogaData != null) {
          _currentYogaId = yogaData['id'] as int?;
        }
      }

      if (_currentYogaId == null) {
        return;
      }

      final camCtrl = Get.find<CameraViewController>();
      final int holdTime = Calculation.timer.elapsed.inSeconds;
      final int accuracy = Calculation.maxAccuracy;

      // Determine completion status based on achieved vs required seconds
      String completionStatus;
      if (holdTime == _requiredSeconds) {
        completionStatus = 'completed';
      } else if (holdTime < _requiredSeconds) {
        completionStatus = 'partial';
      } else {
        completionStatus = 'exceeded';
      }

      double weight = Globals.sharedPreferences.getDouble('weight') ?? 70.0;
      double metValue = widget.exercise_metValue;
      double caloriesBurned = (metValue * weight * holdTime) / 3600;

      // Mark this set completion in the routine progress with required/achieved tracking
      final progressMarked = await camCtrl.markYogaInRoutine(
        userId: userId,
        routineId: widget.routineId!,
        yogaId: _currentYogaId!,
        categoryId: widget.categoryId,
        totalTime: _elapsedseconds,
        accuracy: accuracy.toDouble(),
        holdTime: holdTime,
        calories: caloriesBurned,
        requiredSets: _totalSets,
        achievedSets: _currentSet,
        requiredSeconds: _requiredSeconds,
        achievedSeconds: holdTime,
        routineCycle: 1,
        allowDuplicate: true, // Save each set as separate record
        completionStatus: completionStatus,
      );
      debugPrint("Set marked complete: $progressMarked");
    } catch (e) {
      debugPrint("Error marking set completion: $e");
    }
  }

  void _openReviewModal(String exerciseTitle) {
    final ctrl = Get.find<FeedbackSuggestionsController>();
    final formKey = GlobalKey<FormState>();

    // Always start clean for a new entry
    ctrl.resetForm(); // clears rating, selection, other text, errors, submitting [web:158]

    // Ensure suggestions are ready
    if (ctrl.suggestions.isEmpty && !ctrl.loadingSuggestions.value) {
      Future.microtask(() => ctrl.loadSuggestions());
    }

    showAppModalBottomSheet(
      backgroundColor: AppColors.transparent,
      context: context,
      isScrollControlled: true, // keyboard-safe bottom sheet [web:130]
      builder: (context) {
        // Compact inline loader
        const inlineLoader = AppLoadingDots.compact();

        IconData suggestionIcon(String label) {
          final l = label.toLowerCase();
          if (l.contains('ui')) return Icons.design_services;
          if (l.contains('perf')) return Icons.speed;
          if (l.contains('content')) return Icons.text_snippet;
          if (l.contains('other')) return Icons.lightbulb;
          return Icons.label_outline;
        }

        Color suggestionColor(String label) {
          final l = label.toLowerCase();
          if (l.contains('ui')) return AppColors.grey600;
          if (l.contains('perf')) return AppColors.orange;
          if (l.contains('content')) return AppColors.blue;
          if (l.contains('other')) return AppColors.purple;
          return AppColors.teal800;
        }

        // Full-width, one-per-row tile
        Widget suggestionTile({
          required String label,
          required bool selected,
          required VoidCallback onTap,
          required IconData icon,
          required Color color,
        }) {
          return Semantics(
            button: true,
            selected: selected,
            label: label,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: selected
                      ? color.withValues(alpha: 0.06)
                      : AppColors.grey100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: selected ? color : AppColors.grey300, width: 1.2),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon,
                        size: 18, color: selected ? color : AppColors.teal800),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        softWrap: true,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? color : AppColors.grey600,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        Future<void> onSubmit() async {
          final err = ctrl.validateRating();
          if (err != null) {
            FlashSnackbar.show(
              context,
              message: err,
              messageType: MessageType.warning,
              duration: 3,
            ); // GetX snackbar; no local Scaffold needed [web:160][web:660]
            return;
          }

          final ok =
              await ctrl.submitYogaReviewMain(exerciseTitle: exerciseTitle);

          if (!context.mounted) return;

          if (ok) {
            FlashSnackbar.show(
              context,
              message: 'Thanks for your feedback!',
              messageType: MessageType.success,
              duration: 2,
            ); // Non-blocking success popup [web:160][web:660]

            Navigator.of(context)
                .pop(); // close bottom sheet after popup [web:130]
          } else {
            FlashSnackbar.show(
              context,
              message: ctrl.errorMessage.value ?? 'Submit failed',
              messageType: MessageType.error,
              duration: 3,
            ); // Keep sheet open for retry [web:660]
          }
        }

        return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SingleChildScrollView(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.white.withValues(alpha: 0.95),
                          AppColors.white.withValues(alpha: 0.88),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.black12,
                          blurRadius: 10,
                          spreadRadius: 5,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header
                          Row(
                            children: [
                              Expanded(
                                child: Center(
                                  child: Container(
                                    height: 4,
                                    width: 40,
                                    margin: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      color: AppColors.grey300,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Close',
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close,
                                    color: AppColors.grey600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Align(
                            alignment: Alignment.center,
                            child: Text(
                              'Add Review',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                                color: AppColors.teal800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Rating
                          const Padding(
                            padding: EdgeInsets.only(left: 2),
                            child: Text(
                              'Rate your experience:',
                              style: TextStyle(
                                  fontSize: 18, color: AppColors.grey600),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Obx(() {
                            final sel = ctrl.selectedRating
                                .value; // reactive GetX [web:158]
                            return Wrap(
                              alignment: WrapAlignment.start,
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                ChoiceChip(
                                  label: const Text('Best'),
                                  avatar: const Icon(Icons.emoji_events,
                                      size: 18, color: AppColors.green),
                                  selected: sel == RatingOption.best,
                                  onSelected: (_) =>
                                      ctrl.selectRating(RatingOption.best),
                                  selectedColor:
                                      AppColors.green.withValues(alpha: 0.14),
                                  labelStyle: TextStyle(
                                    color: sel == RatingOption.best
                                        ? AppColors.green
                                        : AppColors.grey600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: sel == RatingOption.best
                                        ? AppColors.green
                                        : AppColors.grey300,
                                    width: 1.2,
                                  ),
                                  backgroundColor: AppColors.grey100,
                                ),
                                ChoiceChip(
                                  label: const Text('Better'),
                                  avatar: const Icon(Icons.trending_up,
                                      size: 18, color: AppColors.purple),
                                  selected: sel == RatingOption.better,
                                  onSelected: (_) =>
                                      ctrl.selectRating(RatingOption.better),
                                  selectedColor:
                                      AppColors.purple.withValues(alpha: 0.14),
                                  labelStyle: TextStyle(
                                    color: sel == RatingOption.better
                                        ? AppColors.purple
                                        : AppColors.grey600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: sel == RatingOption.better
                                        ? AppColors.purple
                                        : AppColors.grey300,
                                    width: 1.2,
                                  ),
                                  backgroundColor: AppColors.grey100,
                                ),
                                ChoiceChip(
                                  label: const Text('Good'),
                                  avatar: const Icon(Icons.thumb_up,
                                      size: 18, color: AppColors.teal800),
                                  selected: sel == RatingOption.good,
                                  onSelected: (_) =>
                                      ctrl.selectRating(RatingOption.good),
                                  selectedColor:
                                      AppColors.teal800.withValues(alpha: 0.14),
                                  labelStyle: TextStyle(
                                    color: sel == RatingOption.good
                                        ? AppColors.teal800
                                        : AppColors.grey600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: sel == RatingOption.good
                                        ? AppColors.teal800
                                        : AppColors.grey300,
                                    width: 1.2,
                                  ),
                                  backgroundColor: AppColors.grey100,
                                ),
                              ],
                            );
                          }),

                          const SizedBox(height: 24),

                          // Suggestions header + refresh
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(left: 2),
                                child: Text(
                                  'Suggestions (optional):',
                                  style: TextStyle(
                                      fontSize: 18, color: AppColors.grey600),
                                ),
                              ),
                              Obx(
                                () => IconButton(
                                  tooltip: 'Refresh',
                                  onPressed: ctrl.loadingSuggestions.value
                                      ? null
                                      : () => ctrl.loadSuggestions(),
                                  icon: ctrl.loadingSuggestions.value
                                      ? const AppLoadingDots.compact()
                                      : const Icon(Icons.refresh,
                                          color: AppColors.grey600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Obx(() {
                            final loading = ctrl
                                .loadingSuggestions.value; // reactive [web:158]
                            final items =
                                ctrl.suggestions; // reactive [web:158]
                            final selectedId = ctrl.selectedSuggestionId.value;

                            if (loading) {
                              return const Align(
                                  alignment: Alignment.centerLeft,
                                  child: inlineLoader);
                            }
                            if (items.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child:
                                    Text('No suggestions available right now'),
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final c = items[i];
                                final selected = selectedId == c.id;
                                final color = suggestionColor(c.label);
                                return suggestionTile(
                                  label: c.label,
                                  selected: selected,
                                  onTap: () => ctrl.selectSuggestion(c.id),
                                  icon: suggestionIcon(c.label),
                                  color: color,
                                );
                              },
                            );
                          }),

                          // Optional "Other" field
                          Obx(() {
                            final isOther = ctrl.selectedSuggestionId.value ==
                                kOtherChoice.id; // reactive [web:158]
                            return AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              switchInCurve: Curves.easeOut,
                              switchOutCurve: Curves.easeIn,
                              child: !isOther
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: TextFormField(
                                        maxLines: 3,
                                        textInputAction: TextInputAction.done,
                                        onChanged: (v) =>
                                            ctrl.suggestionOtherText.value = v,
                                        decoration: InputDecoration(
                                          labelText:
                                              'Describe your suggestion (optional)',
                                          alignLabelWithHint: true,
                                          filled: true,
                                          fillColor: AppColors.grey100,
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: BorderSide.none,
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: const BorderSide(
                                                color: AppColors.primaryColor,
                                                width: 2),
                                          ),
                                        ),
                                      ),
                                    ),
                            );
                          }),

                          const SizedBox(height: 24),

                          // Error banner
                          Obx(() {
                            final err =
                                ctrl.errorMessage.value; // reactive [web:158]
                            if (err == null) return const SizedBox.shrink();
                            return Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.red.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color:
                                        AppColors.red.withValues(alpha: 0.5)),
                              ),
                              child: Text(err,
                                  style: const TextStyle(color: AppColors.red)),
                            );
                          }),

                          // Submit
                          Align(
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: 220,
                              child: Obx(
                                () => ElevatedButton(
                                  onPressed: (ctrl.submitting.value ||
                                          ctrl.selectedRating.value == null)
                                      ? null
                                      : onSubmit,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 40, vertical: 15),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20)),
                                    backgroundColor: AppColors.primaryColor,
                                    foregroundColor: AppColors.white,
                                    elevation: 5,
                                  ),
                                  child: ctrl.submitting.value
                                      ? const AppLoadingDots.compact()
                                      : const Text('Submit',
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ),
                          ),
                        ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ).whenComplete(() {
      ctrl.resetForm();
    });
  }

  Widget _buildSimpleIcon({
    required IconData icon,
    required bool selected,
    required VoidCallback onPressed,
    required Color color,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color:
                selected ? color.withValues(alpha: 0.2) : AppColors.transparent,
            shape: BoxShape.circle,
            border: selected
                ? Border.all(color: color, width: 3)
                : Border.all(color: AppColors.transparent),
          ),
          child: IconButton(
            onPressed: onPressed,
            icon: Icon(
              icon,
              size: 30,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: selected ? color : AppColors.grey600,
          ),
        ),
      ],
    );
  }

  // Get the text field data
  Future<void> _submitReview(String exerciseTitle) async {
    String reviewText = _reviewController.text;
    String? userId = Globals.sharedPreferences.getString('user_id');
    String date = TimezoneUtils.localDateString();

    // Validate input
    if (Selected == null || reviewText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a rating and enter your review.')),
      );
      return;
    }

    if (userId == null || userId.isEmpty) {
      return;
    }

    // Create payload
    Map<String, dynamic> payload = {
      'user_id': userId,
      'date': date.toString(),
      'yoga_name': exerciseTitle,
      'rating': Selected,
      'comments': reviewText,
    };

    // Call API via GetX controller/service
    try {
      final camCtrl = Get.find<CameraViewController>();
      const String apiUrl = URIConstants.yogaReviewMain;
      final response = await camCtrl.postReview(apiUrl, payload);
      debugPrint('Review submission response: $response');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review submitted successfully!')),
      );

      // Clear inputs
      _reviewController.clear();
      setState(() {
        Selected = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Failed to submit review. Please try again.')),
      );
    }
  }
}

// Balloon pop — shown when all sets are complete; wrist or double-tap to advance.
class _BalloonPopWidget extends StatefulWidget {
  final VoidCallback onPop;
  const _BalloonPopWidget({required this.onPop});

  @override
  State<_BalloonPopWidget> createState() => _BalloonPopWidgetState();
}

class _BalloonPopWidgetState extends State<_BalloonPopWidget>
    with TickerProviderStateMixin {
  late final AnimationController _bobController;
  late final Animation<double> _bobAnim;
  late final AnimationController _popController;
  late final Animation<double> _popScale;
  late final Animation<double> _popOpacity;

  bool _popping = false;
  final Set<int> _activePointers = {};

  static const List<Color> _balloonColors = [
    Color(0xFFE53935),
    Color(0xFF8E24AA),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFFB8C00),
  ];
  late final Color _balloonColor;

  @override
  void initState() {
    super.initState();
    _balloonColor =
        _balloonColors[DateTime.now().millisecond % _balloonColors.length];

    _bobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _bobAnim = Tween<double>(begin: -10.0, end: 10.0).animate(
      CurvedAnimation(parent: _bobController, curve: Curves.easeInOut),
    );

    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _popScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.5), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 1.5, end: 0.0), weight: 65),
    ]).animate(CurvedAnimation(parent: _popController, curve: Curves.easeIn));
    _popOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
          parent: _popController,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void dispose() {
    _bobController.dispose();
    _popController.dispose();
    super.dispose();
  }

  void _triggerPop() {
    if (_popping) return;
    setState(() => _popping = true);
    _bobController.stop();
    _popController.forward().then((_) {
      if (mounted) widget.onPop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_bobAnim, _popScale]),
      builder: (context, _) {
        final offset = _popping ? 0.0 : _bobAnim.value;
        final scale = _popping ? _popScale.value : 1.0;
        final opacity = _popping ? _popOpacity.value : 1.0;
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, offset),
            child: Transform.scale(
              scale: scale,
              child: Listener(
                onPointerDown: (e) {
                  _activePointers.add(e.pointer);
                  if (_activePointers.length >= 2) _triggerPop();
                },
                onPointerUp: (e) => _activePointers.remove(e.pointer),
                onPointerCancel: (e) => _activePointers.remove(e.pointer),
                child: GestureDetector(
                  onTap: _triggerPop,
                  onDoubleTap: _triggerPop,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          '🤚 Right wrist to pop!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 64,
                            height: 80,
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: const Alignment(-0.3, -0.4),
                                radius: 0.85,
                                colors: [
                                  _balloonColor.withValues(alpha: 0.85),
                                  _balloonColor,
                                ],
                              ),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(36),
                                topRight: Radius.circular(36),
                                bottomLeft: Radius.circular(36),
                                bottomRight: Radius.circular(28),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _balloonColor.withValues(alpha: 0.5),
                                  blurRadius: 14,
                                  spreadRadius: 3,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Text('🧘', style: TextStyle(fontSize: 22)),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            left: 12,
                            child: Container(
                              width: 13,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -5,
                            child: Container(
                              width: 8,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _balloonColor,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -32,
                            child: Container(
                              width: 1.5,
                              height: 28,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 36),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}