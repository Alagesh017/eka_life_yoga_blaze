import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';

/// Lightweight UI state — updated only when pose eval changes (no periodic timers).
///
/// Superseded by [YogaBlazePracticeHud] + [YogaBlazeCoachScheduler] in production.
@Deprecated('Unused in production practice screen.')
class YogaBlazeSessionUiController extends ChangeNotifier {
  YogaBlazeSessionUiController({
    required this.title,
    required this.imageUrl,
    required this.requiredSeconds,
    required this.totalSets,
    int initialSet = 1,
    int initialYogaIndex = 0,
    this.yogaNameCount = 1,
    this.pipelineReady = false,
  })  : currentSet = initialSet,
        currentYogaIndex = initialYogaIndex {
    displayedAccuracy = ValueNotifier(0);
    coachVisible = ValueNotifier(false);
    feedbackLabel = ValueNotifier('');
  }

  String title;
  String imageUrl;
  int requiredSeconds;
  int totalSets;
  int currentSet;
  int currentYogaIndex;
  int yogaNameCount;
  bool pipelineReady;

  late final ValueNotifier<double> displayedAccuracy;
  late final ValueNotifier<bool> coachVisible;
  late final ValueNotifier<String> feedbackLabel;

  bool showBalloon = false;
  bool showNextYogaButton = false;
  bool _coachInLowBand = false;
  bool _sessionEnded = false;

  Timer? _coachScheduleTimer;
  Timer? _coachPulseHideTimer;

  int _lastLiveAccuracy = -1;
  String _lastRes = '';
  bool _lastBodyTracked = false;

  static const Duration _coachInitialDelay = Duration(seconds: 5);
  static const Duration _coachRepeatInterval = Duration(seconds: 15);
  static const Duration _coachPulseVisible = Duration(seconds: 6);
  static const int _coachCorrectAccuracyMin = 51;

  void updateTitleAndImage(String newTitle, String newImageUrl) {
    title = newTitle;
    imageUrl = newImageUrl;
    notifyListeners();
  }

  void setPipelineReady(bool ready) {
    if (pipelineReady == ready) return;
    pipelineReady = ready;
    notifyListeners();
  }

  /// Called once per processed pose frame (after [Calculation] updates).
  void onPoseEvaluated() {
    if (_sessionEnded) return;

    final live = Calculation.accuracy;
    final res = Calculation.res;
    final bodyTracked = _coachMlTrackingBody();

    if (live == _lastLiveAccuracy &&
        res == _lastRes &&
        bodyTracked == _lastBodyTracked) {
      return;
    }
    _lastLiveAccuracy = live;
    _lastRes = res;
    _lastBodyTracked = bodyTracked;

    if (feedbackLabel.value != res) {
      feedbackLabel.value = res;
    }

    final showAcc = (!bodyTracked || live <= 0) ? 0.0 : live.toDouble();
    if (displayedAccuracy.value != showAcc) {
      displayedAccuracy.value = showAcc;
    }

    if (!bodyTracked || live <= 0) {
      _coachInLowBand = false;
      _endCoachOverlay();
    } else {
      _syncLowAccuracyCoach(showAcc);
    }

    _evaluateHoldCompletion();
  }

  void endSession() {
    _sessionEnded = true;
    _stopCoach();
  }

  @override
  void dispose() {
    endSession();
    displayedAccuracy.dispose();
    coachVisible.dispose();
    feedbackLabel.dispose();
    super.dispose();
  }

  void hideBalloon() {
    if (!showBalloon) return;
    showBalloon = false;
    notifyListeners();
  }

  void resetForNewSet() {
    showBalloon = false;
    showNextYogaButton = false;
    displayedAccuracy.value = 0;
    _lastLiveAccuracy = -1;
    _stopCoach();
    notifyListeners();
  }

  void resetForNewYoga({
    required String newTitle,
    required String newImageUrl,
    int? yogaIndex,
  }) {
    currentSet = 1;
    showBalloon = false;
    showNextYogaButton = false;
    displayedAccuracy.value = 0;
    title = newTitle;
    imageUrl = newImageUrl;
    if (yogaIndex != null) currentYogaIndex = yogaIndex;
    _lastLiveAccuracy = -1;
    _stopCoach();
    notifyListeners();
  }

  bool get hasNextYogaInRoutine =>
      yogaNameCount > 1 && currentYogaIndex < yogaNameCount - 1;

  bool meetsHoldAccuracyThreshold() {
    final displayed = displayedAccuracy.value.round();
    final peak = Calculation.maxAccuracy;
    return math.max(displayed, peak) >= 65;
  }

  bool _coachMlTrackingBody() {
    return Calculation.validFrameCount > Calculation.skipValidFrames;
  }

  String _coachResultLabel() => Calculation.res.toLowerCase().trim();

  bool _coachPoseIsGood(int acc) {
    final r = _coachResultLabel();
    if (r == 'good') return true;
    if (r == 'incomplete') return false;
    return acc >= _coachCorrectAccuracyMin;
  }

  bool _coachShouldWarn(int acc) {
    if (!_coachMlTrackingBody()) return false;
    if (_coachPoseIsGood(acc)) return false;
    if (Calculation.annotationType == 'false') return true;
    final r = _coachResultLabel();
    if (r == 'incomplete' || r == 'fix position') return true;
    return acc <= 50;
  }

  void _syncLowAccuracyCoach(double displayedAcc) {
    if (_sessionEnded || !pipelineReady) {
      _coachInLowBand = false;
      _endCoachOverlay();
      return;
    }

    final acc = displayedAcc.round().clamp(0, 100);
    final shouldWarn = _coachShouldWarn(acc);

    if (!shouldWarn) {
      _coachInLowBand = false;
      _endCoachOverlay();
      return;
    }

    _coachInLowBand = true;
    _startCoachScheduleIfNeeded();
  }

  void _startCoachScheduleIfNeeded() {
    if (_coachScheduleTimer != null) return;
    _coachScheduleTimer = Timer(_coachInitialDelay, () {
      if (_sessionEnded || !_coachInLowBand) return;
      _fireCoachWarningPulse();
      _coachScheduleTimer = Timer.periodic(_coachRepeatInterval, (_) {
        if (_sessionEnded || !_coachInLowBand) {
          _stopCoachScheduleOnly();
          return;
        }
        _fireCoachWarningPulse();
      });
    });
  }

  void _fireCoachWarningPulse() {
    if (_sessionEnded || !_coachInLowBand) return;
    coachVisible.value = true;
    _coachPulseHideTimer?.cancel();
    _coachPulseHideTimer = Timer(_coachPulseVisible, () {
      coachVisible.value = false;
    });
  }

  void _endCoachOverlay() {
    _stopCoachScheduleOnly();
    _coachPulseHideTimer?.cancel();
    _coachPulseHideTimer = null;
    if (coachVisible.value) coachVisible.value = false;
  }

  void _stopCoachScheduleOnly() {
    _coachScheduleTimer?.cancel();
    _coachScheduleTimer = null;
  }

  void _stopCoach() {
    _coachInLowBand = false;
    _endCoachOverlay();
  }

  void _evaluateHoldCompletion() {
    if (_sessionEnded || YogaSequenceRuntime.isActiveSession) return;

    final hold = Calculation.timer.elapsed.inSeconds;
    if (hold < requiredSeconds || !meetsHoldAccuracyThreshold()) return;
    if (currentSet < totalSets) return;
    if (!hasNextYogaInRoutine) return;
    if (showBalloon && showNextYogaButton) return;

    showNextYogaButton = true;
    showBalloon = true;
    notifyListeners();
  }
}
