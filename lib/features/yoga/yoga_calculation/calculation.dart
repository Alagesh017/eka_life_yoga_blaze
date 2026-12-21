// ignore_for_file: unused_local_variable

import 'package:dart_eval/dart_eval.dart';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/common/widgets_lib/app_widgets.dart';
import '../../yoga_blaze/yoga/yoga_angle_input.dart';
import '../yoga_sequence/yoga_sequence_runtime.dart';
import 'calculation_controller.dart';
import 'yoga_dart_eval_prep.dart';

class Calculation {
  static var timer = Stopwatch();
  static String res = "";
  static int accuracy = 0;
  static int validPoses = 0;
  static int maxAccuracy = 0;
  static bool isApiCalled = false;
  /// True when [convert_code_yoga] was loaded before the camera opened.
  static bool logicPreloaded = false;
  static String dartLogicCode = '';
  static String expectedHash = '';
  /// Green dot when true, red when dart_eval fails or returns no score.
  static final ValueNotifier<bool> evalHealthy = ValueNotifier(false);
  static String lastEvalError = '';
  static bool get isSequenceDart =>
      dartLogicCode.contains('step1Main') ||
      dartLogicCode.contains('_sequenceStepName');
  static const int _defaultSkipValidFrames = 10;
  static const int _preloadedSkipValidFrames = 1;
  static const int _preloadedAccuracySkips = 2;
  static bool isPoseCorrect = false;
  static bool get accuracyIsValid => accuracy > 0;
  static int completedPoses = 0;
  static String currentPose = '';

  // ---- Annotation from the generated yoga logic ---------------------------
  // annotationType: 'false' (user is doing a configured wrong pose),
  //                 'good'  (pose is good), or 'none'.
  // annotationLabel / annotation: label + description to show the user.
  static String annotationType = 'none';
  static String annotationLabel = '';
  static String annotation = '';

  /// Optional hook (camera sets this) to refresh UI such as the form coach.
  static void Function()? onAfterPoseEvaluated;

  static void _clearAnnotation() {
    annotationType = 'none';
    annotationLabel = '';
    annotation = '';
  }

  static int currentPoseIndex = 0;
  static int totalSteps = 1;
  static bool sequenceComplete = false;
  static bool stepCompleted = false;
  static int nextPoseIndex = 0;
  static int _lastAdvancedFromStep = -1;
  static int _sequenceGoodHoldFrames = 0;
  static DateTime? _sequenceGoodHoldStartedAt;
  static const Duration _sequenceStepHoldDuration = Duration(seconds: 1);
  /// Sequence steps count as good at this accuracy (hold timer starts here).
  static const int sequenceGoodAccuracyMin = 70;
  /// 0..1 progress for the current step hold (shown on sequence UI).
  static double sequenceStepHoldProgress = 0;
  static final ValueNotifier<double> sequenceHoldProgressNotifier =
      ValueNotifier(0);
  static bool isAccuracyPaused = false;
  static int validFrameCount = 0;
  static int skipValidFrames = _defaultSkipValidFrames;
  static List<int> frameAccuracies = [];
  static const int skipAccuracies = 20;
  static int _remainingAccuracySkips = skipAccuracies;
  static bool _landmarkPipelineBusy = false;
  static DateTime? _lastLandmarkPipelineAt;
  static const Duration _landmarkMinInterval = Duration(milliseconds: 66);
  static const Duration _bodyHoldDuration = Duration(milliseconds: 450);
  static YogaAngleInput? _lastBodyInput;
  static DateTime? _lastBodyInputAt;

  // Controller instance - lazy initialization
  static CalculationController? _controllerInstance;
  static CalculationController get _controller {
    _controllerInstance ??= Get.find<CalculationController>();
    return _controllerInstance!;
  }

  static int shoulderElbowHipLeftAngle = 0;
  static int shoulderElbowHipRightAngle = 0;
  static int shoulderElbowWristLeftAngle = 0;
  static int shoulderElbowWristRightAngle = 0;
  static int hipKneeAnkleLeftAngle = 0;
  static int hipKneeAnkleRightAngle = 0;
  static int shoulderHipElbowLeftAngle = 0;
  static int shoulderHipElbowRightAngle = 0;
  static int shoulderHipKneeLeftAngle = 0;
  static int shoulderHipKneeRightAngle = 0;
  static int elbowShoulderWristLeftAngle = 0;
  static int elbowShoulderWristRightAngle = 0;
  static int elbowShoulderHipLeftAngle = 0;
  static int elbowShoulderHipRightAngle = 0;
  static int shoulderHipShoulderAngle = 0;
  static int angleBetweenHands = 0;
  static int angleBetweenLegs = 0;
  static int wristKneeHipRightAngle = 0;
  static int wristKneeHipLeftAngle = 0;

  // Screen-space wrist positions (updated every frame by PosePainter)
  // Index 15 = left wrist, Index 16 = right wrist (MediaPipe/MLKit)
  static int lastRightWristX = 0;
  static int lastRightWristY = 0;
  static int lastLeftWristX = 0;
  static int lastLeftWristY = 0;

  /// Called after [convert_code_yoga] succeeds, before opening the camera.
  static void _installDartLogic(String rawCode) {
    dartLogicCode = YogaDartEvalPrep.prepare(rawCode);
    skipValidFrames = _preloadedSkipValidFrames;
    if (YogaSequenceRuntime.enabled && isSequenceDart) {
      _remainingAccuracySkips = 0;
    } else {
      _remainingAccuracySkips = _preloadedAccuracySkips;
    }
  }

  static void preloadLogic({
    required String dartLogicCode,
    required String expectedHash,
  }) {
    _installDartLogic(dartLogicCode);
    Calculation.expectedHash = expectedHash;
    isApiCalled = true;
    logicPreloaded = true;
    skipValidFrames = _preloadedSkipValidFrames;
    if (!YogaSequenceRuntime.enabled || !isSequenceDart) {
      _remainingAccuracySkips = _preloadedAccuracySkips;
    }
    warmUpEval();
  }

  /// Same as [preloadLogic] but yields so the loader can paint before JIT compile.
  static Future<void> preloadLogicAsync({
    required String dartLogicCode,
    required String expectedHash,
  }) async {
    _installDartLogic(dartLogicCode);
    Calculation.expectedHash = expectedHash;
    isApiCalled = true;
    logicPreloaded = true;
    skipValidFrames = _preloadedSkipValidFrames;
    if (!YogaSequenceRuntime.enabled || !isSequenceDart) {
      _remainingAccuracySkips = _preloadedAccuracySkips;
    }
    await Future<void>.delayed(Duration.zero);
    warmUpEval();
  }

  /// JIT-compile dart_eval logic on the loading screen so camera starts fast.
  static void warmUpEval() {
    if (dartLogicCode.isEmpty) {
      evalHealthy.value = false;
      return;
    }
    try {
      final result = _evalMain(
        elbowShoulderHipLeftAngle: 0,
        elbowShoulderHipRightAngle: 0,
        shoulderElbowHipLeftAngle: 0,
        shoulderElbowHipRightAngle: 0,
        hipKneeAnkleLeftAngle: 0,
        hipKneeAnkleRightAngle: 0,
        shoulderHipElbowLeftAngle: 0,
        shoulderHipElbowRightAngle: 0,
        shoulderHipKneeLeftAngle: 0,
        shoulderHipKneeRightAngle: 0,
        elbowShoulderWristLeftAngle: 0,
        elbowShoulderWristRightAngle: 0,
        shoulderHipShoulderAngle: 0,
        shoulderElbowWristLeftAngle: 0,
        shoulderElbowWristRightAngle: 0,
        angleBetweenHands: 0,
        angleBetweenLegs: 0,
        areBothHandsAboveNose: false,
        isAnyHandAboveNose: false,
        isAnyLegAboveNose: false,
      );
      _markEvalResultHealthy(result);
    } catch (e, st) {
      lastEvalError = e.toString();
      evalHealthy.value = false;
      debugPrint('warmUpEval: $e\n$st');
    }
  }

  static void _markEvalResultHealthy(dynamic result) {
    if (result is! Map) {
      evalHealthy.value = false;
      lastEvalError = 'Eval did not return a Map';
      return;
    }
    lastEvalError = '';
    evalHealthy.value = true;
  }

  static void resetState({bool keepDartLogic = false}) {
    final savedCode = keepDartLogic ? dartLogicCode : '';
    final savedHash = keepDartLogic ? expectedHash : '';
    final wasPreloaded = keepDartLogic && logicPreloaded;

    timer.reset();
    timer.stop();
    res = "";
    _clearAnnotation();
    accuracy = 0;
    isApiCalled = false;
    dartLogicCode = '';
    expectedHash = '';
    logicPreloaded = false;
    evalHealthy.value = false;
    lastEvalError = '';
    maxAccuracy = 0;
    validPoses = 0;
    completedPoses = 0;
    currentPoseIndex = 0;
    totalSteps = YogaSequenceRuntime.config.totalSteps;
    sequenceComplete = false;
    stepCompleted = false;
    nextPoseIndex = 0;
    _lastAdvancedFromStep = -1;
    _sequenceGoodHoldFrames = 0;
    _sequenceGoodHoldStartedAt = null;
    sequenceStepHoldProgress = 0;
    sequenceHoldProgressNotifier.value = 0;
    YogaSequenceRuntime.evalTotalSteps = 1;
    isAccuracyPaused = false;
    validFrameCount = 0;
    frameAccuracies.clear();
    _remainingAccuracySkips = skipAccuracies;
    skipValidFrames = _defaultSkipValidFrames;
    _lastBodyInput = null;
    _lastBodyInputAt = null;

    if (wasPreloaded && savedCode.isNotEmpty) {
      dartLogicCode = savedCode;
      expectedHash = savedHash;
      isApiCalled = true;
      logicPreloaded = true;
      skipValidFrames = _preloadedSkipValidFrames;
      if (YogaSequenceRuntime.enabled && isSequenceDart) {
        _remainingAccuracySkips = 0;
      } else {
        _remainingAccuracySkips = _preloadedAccuracySkips;
      }
    }
  }

  // ✅ CALL THIS ON CAMERA SWITCH
  static void resetAccuracySkipForCameraSwitch() {
    if (logicPreloaded && dartLogicCode.isNotEmpty) {
      _remainingAccuracySkips = _preloadedAccuracySkips;
      skipValidFrames = _preloadedSkipValidFrames;
    } else {
      _remainingAccuracySkips = skipAccuracies;
      skipValidFrames = _defaultSkipValidFrames;
    }
  }

  static dynamic _evalMain({
    required int elbowShoulderHipLeftAngle,
    required int elbowShoulderHipRightAngle,
    required int shoulderElbowHipLeftAngle,
    required int shoulderElbowHipRightAngle,
    required int hipKneeAnkleLeftAngle,
    required int hipKneeAnkleRightAngle,
    required int shoulderHipElbowLeftAngle,
    required int shoulderHipElbowRightAngle,
    required int shoulderHipKneeLeftAngle,
    required int shoulderHipKneeRightAngle,
    required int elbowShoulderWristLeftAngle,
    required int elbowShoulderWristRightAngle,
    required int shoulderHipShoulderAngle,
    required int shoulderElbowWristLeftAngle,
    required int shoulderElbowWristRightAngle,
    required int angleBetweenHands,
    required int angleBetweenLegs,
    required bool areBothHandsAboveNose,
    required bool isAnyHandAboveNose,
    required bool isAnyLegAboveNose,
  }) {
    return eval(dartLogicCode, function: 'main', args: [
      elbowShoulderHipLeftAngle,
      elbowShoulderHipRightAngle,
      shoulderElbowHipLeftAngle,
      shoulderElbowHipRightAngle,
      hipKneeAnkleLeftAngle,
      hipKneeAnkleRightAngle,
      shoulderHipElbowLeftAngle,
      shoulderHipElbowRightAngle,
      shoulderHipKneeLeftAngle,
      shoulderHipKneeRightAngle,
      elbowShoulderWristLeftAngle,
      elbowShoulderWristRightAngle,
      shoulderHipShoulderAngle,
      shoulderElbowWristLeftAngle,
      shoulderElbowWristRightAngle,
      angleBetweenHands,
      angleBetweenLegs,
      areBothHandsAboveNose,
      isAnyHandAboveNose,
      isAnyLegAboveNose,
      res,
      completedPoses,
      currentPoseIndex,
    ]);
  }

  /// Blaze normalized landmarks → [YogaAngleInput] → backend `main(...)` (sample `lib/yoga`).
  static Future<void> processYogaAngleInput(
    YogaAngleInput input,
    String exerciseTitle, {
    int? yogaCodeId,
    bool bodyMissing = false,
    bool allowBriefBodyHold = false,
  }) async {
    final now = DateTime.now();
    if (_landmarkPipelineBusy) return;
    if (_lastLandmarkPipelineAt != null &&
        now.difference(_lastLandmarkPipelineAt!) < _landmarkMinInterval) {
      return;
    }
    _landmarkPipelineBusy = true;
    _lastLandmarkPipelineAt = now;

    try {
      if (isAccuracyPaused) return;

      var effective = input;
      if (bodyMissing) {
        if (allowBriefBodyHold &&
            _lastBodyInput != null &&
            _lastBodyInputAt != null &&
            now.difference(_lastBodyInputAt!) < _bodyHoldDuration) {
          effective = _lastBodyInput!;
        } else {
          accuracy = 0;
          _clearAnnotation();
          validFrameCount = 0;
          if (timer.isRunning) timer.stop();
          return;
        }
      } else {
        _lastBodyInput = input;
        _lastBodyInputAt = now;
      }

      elbowShoulderHipLeftAngle = effective.elbowShoulderHipLeft;
      elbowShoulderHipRightAngle = effective.elbowShoulderHipRight;
      shoulderElbowHipLeftAngle = effective.shoulderElbowHipLeft;
      shoulderElbowHipRightAngle = effective.shoulderElbowHipRight;
      hipKneeAnkleLeftAngle = effective.hipKneeAnkleLeft;
      hipKneeAnkleRightAngle = effective.hipKneeAnkleRight;
      shoulderHipElbowLeftAngle = effective.shoulderHipElbowLeft;
      shoulderHipElbowRightAngle = effective.shoulderHipElbowRight;
      shoulderHipKneeLeftAngle = effective.shoulderHipKneeLeft;
      shoulderHipKneeRightAngle = effective.shoulderHipKneeRight;
      elbowShoulderWristLeftAngle = effective.elbowShoulderWristLeft;
      elbowShoulderWristRightAngle = effective.elbowShoulderWristRight;
      shoulderHipShoulderAngle = effective.shoulderHipShoulder;
      shoulderElbowWristLeftAngle = effective.shoulderElbowWristLeft;
      shoulderElbowWristRightAngle = effective.shoulderElbowWristRight;
      angleBetweenHands = effective.angleBetweenHands;
      angleBetweenLegs = effective.angleBetweenLegs;

      validFrameCount++;
      if (validFrameCount <= skipValidFrames) return;

      if (!isApiCalled && !logicPreloaded) {
        if (yogaCodeId == null) return;
        final result = await _controller.getYogaLogicCode(yogaCodeId: yogaCodeId);
        if (result != null) {
          _installDartLogic(result['dartLogicCode']?.toString() ?? '');
          expectedHash = result['expectedHash'] ?? '';
          isApiCalled = true;
          warmUpEval();
        }
      }

      if (dartLogicCode.isEmpty) return;

      try {
        final result = _evalMain(
          elbowShoulderHipLeftAngle: elbowShoulderHipLeftAngle,
          elbowShoulderHipRightAngle: elbowShoulderHipRightAngle,
          shoulderElbowHipLeftAngle: shoulderElbowHipLeftAngle,
          shoulderElbowHipRightAngle: shoulderElbowHipRightAngle,
          hipKneeAnkleLeftAngle: hipKneeAnkleLeftAngle,
          hipKneeAnkleRightAngle: hipKneeAnkleRightAngle,
          shoulderHipElbowLeftAngle: shoulderHipElbowLeftAngle,
          shoulderHipElbowRightAngle: shoulderHipElbowRightAngle,
          shoulderHipKneeLeftAngle: shoulderHipKneeLeftAngle,
          shoulderHipKneeRightAngle: shoulderHipKneeRightAngle,
          elbowShoulderWristLeftAngle: elbowShoulderWristLeftAngle,
          elbowShoulderWristRightAngle: elbowShoulderWristRightAngle,
          shoulderHipShoulderAngle: shoulderHipShoulderAngle,
          shoulderElbowWristLeftAngle: shoulderElbowWristLeftAngle,
          shoulderElbowWristRightAngle: shoulderElbowWristRightAngle,
          angleBetweenHands: angleBetweenHands,
          angleBetweenLegs: angleBetweenLegs,
          areBothHandsAboveNose: effective.areBothHandsAboveNose,
          isAnyHandAboveNose: effective.isAnyHandAboveNose,
          isAnyLegAboveNose: effective.isAnyLegAboveNose,
        );
        await _applyEvalResult(result);
      } catch (e, st) {
        lastEvalError = e.toString();
        evalHealthy.value = false;
        debugPrint('Eval error: $e\n$st');
      }
    } finally {
      _landmarkPipelineBusy = false;
    }
  }

  static Future<void> processLandmarkData(
    List<int> xAxisData,
    List<int> yAxisData,
    String exerciseTitle, {
    int? yogaCodeId,
  }) async {
    final now = DateTime.now();
    if (_landmarkPipelineBusy) return;
    if (_lastLandmarkPipelineAt != null &&
        now.difference(_lastLandmarkPipelineAt!) < _landmarkMinInterval) {
      return;
    }
    _landmarkPipelineBusy = true;
    _lastLandmarkPipelineAt = now;

    try {
      await _processLandmarkDataCore(
        xAxisData,
        yAxisData,
        exerciseTitle,
        yogaCodeId: yogaCodeId,
      );
    } finally {
      _landmarkPipelineBusy = false;
    }
  }

  static Future<void> _processLandmarkDataCore(
    List<int> xAxisData,
    List<int> yAxisData,
    String exerciseTitle, {
    int? yogaCodeId,
  }) async {
    // Index 15 = left wrist, Index 16 = right wrist
    lastRightWristX = xAxisData[16];
    lastRightWristY = yAxisData[16];
    lastLeftWristX = xAxisData[15];
    lastLeftWristY = yAxisData[15];
    if (isAccuracyPaused) return;

    if (xAxisData.length == 33 && yAxisData.length == 33) {
      validFrameCount++;
      if (validFrameCount <= skipValidFrames) return;

      final angles = YogaAngleInput.fromScreenAxes(xAxisData, yAxisData);
      elbowShoulderHipLeftAngle = angles.elbowShoulderHipLeft;
      elbowShoulderHipRightAngle = angles.elbowShoulderHipRight;
      shoulderElbowHipLeftAngle = angles.shoulderElbowHipLeft;
      shoulderElbowHipRightAngle = angles.shoulderElbowHipRight;
      shoulderElbowWristLeftAngle = angles.shoulderElbowWristLeft;
      shoulderElbowWristRightAngle = angles.shoulderElbowWristRight;
      hipKneeAnkleLeftAngle = angles.hipKneeAnkleLeft;
      hipKneeAnkleRightAngle = angles.hipKneeAnkleRight;
      shoulderHipElbowLeftAngle = angles.shoulderHipElbowLeft;
      shoulderHipElbowRightAngle = angles.shoulderHipElbowRight;
      shoulderHipKneeLeftAngle = angles.shoulderHipKneeLeft;
      shoulderHipKneeRightAngle = angles.shoulderHipKneeRight;
      elbowShoulderWristLeftAngle = angles.elbowShoulderWristLeft;
      elbowShoulderWristRightAngle = angles.elbowShoulderWristRight;
      shoulderHipShoulderAngle = angles.shoulderHipShoulder;
      angleBetweenHands = angles.angleBetweenHands;
      angleBetweenLegs = angles.angleBetweenLegs;
      wristKneeHipLeftAngle = calculateAngle(
        [xAxisData[15], yAxisData[15]],
        [xAxisData[25], yAxisData[25]],
        [xAxisData[23], yAxisData[23]],
      );
      wristKneeHipRightAngle = calculateAngle(
        [xAxisData[16], yAxisData[16]],
        [xAxisData[26], yAxisData[26]],
        [xAxisData[24], yAxisData[24]],
      );

      final areBothHandsAboveNose = angles.areBothHandsAboveNose;
      final isAnyHandAboveNose = angles.isAnyHandAboveNose;
      final isAnyLegAboveNose = angles.isAnyLegAboveNose;

      // debugPrint(" Angle Values:");
      // debugPrint(
      //     "hipKneeAnkle: $hipKneeAnkleLeftAngle, $hipKneeAnkleRightAngle");
      // debugPrint(
      //     "shoulderHipKnee: $shoulderHipKneeLeftAngle, $shoulderHipKneeRightAngle");
      // debugPrint(
      //     "shoulderHipElbow: $shoulderHipElbowLeftAngle, $shoulderHipElbowRightAngle");
      // debugPrint(
      //     "shoulderElbowWrist: $shoulderElbowWristLeftAngle, $shoulderElbowWristRightAngle");
      // debugPrint("angleBetweenHands: $angleBetweenHands");
      // debugPrint(" angleBetweenLegs: $angleBetweenLegs");

      if (!isApiCalled) {
        if (yogaCodeId == null) return;

        final result = await _controller.getYogaLogicCode(
          yogaCodeId: yogaCodeId,
        );
        if (result != null) {
          _installDartLogic(result['dartLogicCode']?.toString() ?? '');
          expectedHash = result['expectedHash'] ?? '';
          isApiCalled = true;
          warmUpEval();
        }
      }

      if (dartLogicCode.isNotEmpty) {
        try {
          final result = _evalMain(
            elbowShoulderHipLeftAngle: elbowShoulderHipLeftAngle,
            elbowShoulderHipRightAngle: elbowShoulderHipRightAngle,
            shoulderElbowHipLeftAngle: shoulderElbowHipLeftAngle,
            shoulderElbowHipRightAngle: shoulderElbowHipRightAngle,
            hipKneeAnkleLeftAngle: hipKneeAnkleLeftAngle,
            hipKneeAnkleRightAngle: hipKneeAnkleRightAngle,
            shoulderHipElbowLeftAngle: shoulderHipElbowLeftAngle,
            shoulderHipElbowRightAngle: shoulderHipElbowRightAngle,
            shoulderHipKneeLeftAngle: shoulderHipKneeLeftAngle,
            shoulderHipKneeRightAngle: shoulderHipKneeRightAngle,
            elbowShoulderWristLeftAngle: elbowShoulderWristLeftAngle,
            elbowShoulderWristRightAngle: elbowShoulderWristRightAngle,
            shoulderHipShoulderAngle: shoulderHipShoulderAngle,
            shoulderElbowWristLeftAngle: shoulderElbowWristLeftAngle,
            shoulderElbowWristRightAngle: shoulderElbowWristRightAngle,
            angleBetweenHands: angleBetweenHands,
            angleBetweenLegs: angleBetweenLegs,
            areBothHandsAboveNose: areBothHandsAboveNose,
            isAnyHandAboveNose: isAnyHandAboveNose,
            isAnyLegAboveNose: isAnyLegAboveNose,
          );

          await _applyEvalResult(result);
        } catch (e, st) {
          lastEvalError = e.toString();
          evalHealthy.value = false;
          debugPrint('Eval error: $e\n$st');
        }
      }
    } else {
      accuracy = 0;
      _clearAnnotation();
      validFrameCount = 0;
      if (timer.isRunning) timer.stop();
    }
  }

  static Future<void> _applyEvalResult(dynamic result) async {
    if (result == null) return;

    res = '${result['res'] ?? ''}';
    validPoses = _asInt(result['validPosesCount'], validPoses);
    currentPose = '${result['currentPose'] ?? ''}';

    final evalTotal = _asInt(result['totalSteps'], 0);
    if (YogaSequenceRuntime.enabled && evalTotal > 1) {
      YogaSequenceRuntime.evalTotalSteps = evalTotal;
    }
    totalSteps = YogaSequenceRuntime.enabled
        ? (evalTotal > 0
            ? evalTotal
            : YogaSequenceRuntime.sessionTotalSteps)
        : 1;

    sequenceComplete = _asBool(result['sequenceComplete']);
    final int computedAccuracy = _asInt(result['accuracy'], 0);
    nextPoseIndex = _asInt(result['nextPoseIndex'], currentPoseIndex);

    if (!YogaSequenceRuntime.isActiveSession) {
      currentPoseIndex = _asInt(result['currentPoseIndex'], currentPoseIndex);
      stepCompleted = _asBool(result['stepCompleted']);
    }

    if (validPoses > completedPoses) completedPoses = validPoses;

    if (_remainingAccuracySkips > 0) {
      _remainingAccuracySkips--;
      accuracy = 0;
      if (YogaSequenceRuntime.isActiveSession) {
        stepCompleted = false;
      }
      _clearAnnotation();
    } else {
      accuracy = computedAccuracy;

      annotationType = (result['annotationType'] ?? 'none').toString();
      annotationLabel = (result['annotationLabel'] ?? '').toString();
      annotation = (result['annotation'] ?? '').toString();

      if (accuracy > maxAccuracy) maxAccuracy = accuracy;
      if (accuracy > 0) frameAccuracies.add(accuracy);

      if (frameAccuracies.length == 20) {
        final sumAccuracy = frameAccuracies.reduce((a, b) => a + b);
        final meanAccuracy = sumAccuracy / frameAccuracies.length;
        final variance = frameAccuracies
                .map((x) => pow(x - meanAccuracy, 2))
                .reduce((a, b) => a + b) /
            frameAccuracies.length;
        sqrt(variance);
        frameAccuracies.clear();
      }

      if (!YogaSequenceRuntime.isActiveSession) {
        if (accuracy >= sequenceGoodAccuracyMin) {
          if (!timer.isRunning) timer.start();
        } else {
          if (timer.isRunning) timer.stop();
        }
      } else {
        stepCompleted = accuracy >= sequenceGoodAccuracyMin;
      }
    }

    _maybeAdvanceSequenceStep(result, accuracy);
    _markEvalResultHealthy(result);
    onAfterPoseEvaluated?.call();
  }

  static void _maybeAdvanceSequenceStep(
    Map<dynamic, dynamic> result,
    int effectiveAccuracy,
  ) {
    if (!YogaSequenceRuntime.isActiveSession) return;

    final bool completed = effectiveAccuracy >= sequenceGoodAccuracyMin;
    if (!completed) {
      _sequenceGoodHoldFrames = 0;
      _sequenceGoodHoldStartedAt = null;
      sequenceStepHoldProgress = 0;
      sequenceHoldProgressNotifier.value = 0;
      return;
    }

    _sequenceGoodHoldStartedAt ??= DateTime.now();
    final held = DateTime.now().difference(_sequenceGoodHoldStartedAt!);
    sequenceStepHoldProgress =
        (held.inMilliseconds / _sequenceStepHoldDuration.inMilliseconds)
            .clamp(0.0, 1.0);
    sequenceHoldProgressNotifier.value = sequenceStepHoldProgress;
    if (held < _sequenceStepHoldDuration) return;

    final int step = currentPoseIndex;
    final int next = _asInt(result['nextPoseIndex'], currentPoseIndex);
    final bool complete = _asBool(result['sequenceComplete']);

    if (step <= _lastAdvancedFromStep) return;

    YogaSequenceRuntime.recordStepIfNeeded(
      stepIndex: step,
      accuracy: maxAccuracy > 0 ? maxAccuracy : effectiveAccuracy,
      holdSeconds: 0,
    );
    _lastAdvancedFromStep = step;
    _sequenceGoodHoldFrames = 0;
    _sequenceGoodHoldStartedAt = null;
    sequenceStepHoldProgress = 0;
    sequenceHoldProgressNotifier.value = 0;

    if (!complete && next > step) {
      jumpToSequenceStep(next);
    }
  }

  static void syncSequenceStepRecorded(int stepIndex) {
    _lastAdvancedFromStep = stepIndex;
  }

  static void resetSequenceHoldProgress() {
    _sequenceGoodHoldStartedAt = null;
    sequenceStepHoldProgress = 0;
    sequenceHoldProgressNotifier.value = 0;
  }

  static void jumpToSequenceStep(int stepIndex) {
    currentPoseIndex = stepIndex;
    maxAccuracy = 0;
    frameAccuracies.clear();
    resetSequenceHoldProgress();
    _remainingAccuracySkips =
        logicPreloaded ? _preloadedAccuracySkips : skipAccuracies;
    if (timer.isRunning) {
      timer.stop();
      timer.reset();
    }
  }

  static int sequenceSessionTotalSteps() {
    return totalSteps > 1 ? totalSteps : YogaSequenceRuntime.sessionTotalSteps;
  }

  static bool isSequenceSessionFinished() {
    if (!YogaSequenceRuntime.isActiveSession) return false;
    final total = sequenceSessionTotalSteps();
    if (total <= 0) return false;
    return YogaSequenceRuntime.completedStepCount >= total;
  }

  static int _asInt(dynamic value, [int fallback = 0]) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.toLowerCase();
      return v == 'true' || v == '1';
    }
    return false;
  }

  static int calculateAngle(List<int> a, List<int> b, List<int> c) {
    var aOffset = Offset(a[0].toDouble(), a[1].toDouble());
    var bOffset = Offset(b[0].toDouble(), b[1].toDouble());
    var cOffset = Offset(c[0].toDouble(), c[1].toDouble());

    var radian = atan2(cOffset.dy - bOffset.dy, cOffset.dx - bOffset.dx) -
        atan2(aOffset.dy - bOffset.dy, aOffset.dx - bOffset.dx);
    var angle = (radian.abs() * 180.0) / pi;
    if (angle > 180.0) angle = 360.0 - angle;
    return angle.toInt();
  }
}