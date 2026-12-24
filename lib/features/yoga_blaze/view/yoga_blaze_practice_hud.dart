import 'dart:async';

import 'package:flutter/material.dart';

import '../../yoga/camera_view/widgets/yoga_exercise_review_sheet.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import '../../yoga/voice/yoga_practice_voice.dart';
import '../accuracy/yoga_accuracy_display_controller.dart';
import '../session/yoga_session_manager.dart';
import '../ui/yoga_blaze_coach_scheduler.dart';
import '../ui/yoga_blaze_lite_hud.dart';
import '../yoga/yoga_wrist_balloon_advance.dart';

/// HUD layer for [YogaBlazePracticeScreen] — isolated rebuilds, throttled accuracy sync.
class YogaBlazePracticeHud extends StatefulWidget {
  const YogaBlazePracticeHud({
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
    required this.onSkipPose,
    required this.cameraBusy,
    required this.accuracyDisplay,
    required this.session,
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
  final VoidCallback onSkipPose;
  final ValueNotifier<bool> cameraBusy;
  final YogaAccuracyDisplayController accuracyDisplay;
  final YogaSessionManager session;

  @override
  State<YogaBlazePracticeHud> createState() => YogaBlazePracticeHudState();
}

class YogaBlazePracticeHudState extends State<YogaBlazePracticeHud> {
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
    widget.accuracyDisplay.displayed.addListener(_onDisplayedAccuracy);
    _cameraBusy = widget.cameraBusy.value;
    _accuracy = widget.accuracyDisplay.displayed.value.round();
  }

  void _onDisplayedAccuracy() {
    if (!mounted) return;
    final v = widget.accuracyDisplay.displayed.value.round();
    if (v == _accuracy) return;
    setState(() => _accuracy = v);
  }

  void _cameraBusyChanged() {
    final v = widget.cameraBusy.value;
    if (v == _cameraBusy) return;
    setState(() => _cameraBusy = v);
  }

  @override
  void dispose() {
    widget.cameraBusy.removeListener(_cameraBusyChanged);
    widget.accuracyDisplay.displayed.removeListener(_onDisplayedAccuracy);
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
    if (!body || live <= 0) {
      widget.accuracyDisplay.forceDisplayed(0);
    }
    final status = Calculation.res;
    final displayedAcc = widget.accuracyDisplay.displayed.value.round();

    final now = DateTime.now();
    if (_lastHudPaint != null &&
        now.difference(_lastHudPaint!) < const Duration(milliseconds: 100)) {
      return;
    }
    final hold =
        Calculation.timer.isRunning ? Calculation.timer.elapsed.inSeconds : 0;
    final peak = Calculation.maxAccuracy;
    final meetsAcc =
        displayedAcc >= 65 || peak >= 65 || acc >= 65 || _accuracy >= 65;
    var switchSet = _showSwitchSet;
    if (!YogaSequenceRuntime.isActiveSession &&
        Calculation.timer.isRunning &&
        hold >= requiredSeconds &&
        meetsAcc &&
        currentSet < totalSets) {
      switchSet = true;
    }

    _coachScheduler.sync(
      displayedAccuracy: widget.accuracyDisplay.displayed.value,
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
    if (widget.session.sequenceAwaitingNextYoga) {
      balloon = true;
      nextYoga = true;
    } else if (!YogaSequenceRuntime.isActiveSession &&
        currentSet >= totalSets &&
        yogaNameCount > 1 &&
        yogaIndex < yogaNameCount - 1) {
      final meets =
          Calculation.timer.isRunning && hold >= requiredSeconds && meetsAcc;
      if (meets) {
        balloon = true;
        nextYoga = true;
      }
    }

    if (status == _status &&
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
        onSkipPose: widget.onSkipPose,
        onReview: () => showYogaExerciseReviewSheet(context, widget.title),
        onCoachOverlayFinished: _onCoachOverlayFinished,
      ),
    );
  }
}
