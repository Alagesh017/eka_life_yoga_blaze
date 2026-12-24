import 'dart:async';

import 'package:flutter/material.dart';

import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import '../../../styles/themes/app_colors.dart';
import 'package:flutter/scheduler.dart';

import 'yoga_blaze_routine_progress.dart';
import 'yoga_blaze_session_advance.dart';
import 'yoga_blaze_session_submit.dart';
import 'yoga_session_snapshot.dart';
import 'yoga_skip_pose_dialog.dart';
import 'yoga_timer_manager.dart';

/// Routine/set progression, skip/previous, exit snapshots (production Blaze).
class YogaSessionManager {
  YogaSessionManager({
    required this.launchArgs,
    required this.timerManager,
    required this.totalSets,
    required this.requiredSeconds,
    int initialSet = 1,
    int initialYogaIndex = 0,
  })  : currentSet = initialSet,
        currentYogaIndex = initialYogaIndex;

  final YogaExerciseLaunchArgs launchArgs;
  final YogaTimerManager timerManager;
  final int totalSets;
  final int requiredSeconds;

  int currentSet;
  int currentYogaIndex;
  bool isAdvancing = false;

  int cumulativeHoldTime = 0;
  int cumulativeElapsedTime = 0;
  int maxAccuracyAcrossSets = 0;
  bool lastSetAlreadyAccumulated = false;

  bool sequenceCompleteUiShown = false;
  bool sequenceAwaitingNextYoga = false;

  YogaSessionSnapshot captureSnapshot() => timerManager.captureSnapshot();

  bool get hasNextYogaInRoutine =>
      launchArgs.allYogaNames.length > 1 &&
      currentYogaIndex < launchArgs.allYogaNames.length - 1;

  /// Before camera teardown / exit (legacy [_saveProgressBeforeExit]).
  Future<void> saveProgressBeforeExit() async {
    final snap = captureSnapshot();
    if (snap.holdSeconds < 5 || launchArgs.routineId == null) return;

    await YogaBlazeRoutineProgress.markCurrentSet(
      args: launchArgs,
      currentYogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
      currentSet: currentSet,
      totalSets: totalSets,
      capturedHoldTime: snap.holdSeconds,
      capturedElapsedTime: snap.sessionElapsedSeconds,
      capturedAccuracy: snap.effectiveAccuracy,
      forceStatus: 'exceeded',
    );

    cumulativeHoldTime += snap.holdSeconds;
    cumulativeElapsedTime += snap.sessionElapsedSeconds;
    if (snap.effectiveAccuracy > maxAccuracyAcrossSets) {
      maxAccuracyAcrossSets = snap.effectiveAccuracy;
    }
    lastSetAlreadyAccumulated = true;
  }

  Future<void> handleSkipPoseTap(BuildContext context) async {
    if (isAdvancing) return;

    if (YogaSequenceRuntime.isActiveSession) {
      await skipCurrentSequenceStep(context);
      return;
    }

    if (!hasNextYogaInRoutine) return;

    final confirmed = await showYogaSkipPoseWarningDialog(context);
    if (!confirmed || !context.mounted) return;

    await skipToNextYoga(context);
  }

  Future<void> skipCurrentSequenceStep(BuildContext context) async {
    if (!YogaSequenceRuntime.isActiveSession || isAdvancing) return;

    final step = Calculation.currentPoseIndex;
    final total = Calculation.sequenceSessionTotalSteps();
    final isLast = step >= total - 1;

    YogaSequenceRuntime.recordSkippedStep(step);
    Calculation.syncSequenceStepRecorded(step);
    Calculation.resetSequenceHoldProgress();

    if (isLast) {
      await onSequenceSessionComplete(context, skippedLastStep: true);
      return;
    }

    Calculation.jumpToSequenceStep(step + 1);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Skipped step ${step + 1} — '
          '${YogaSequenceRuntime.config.stepTitle(step + 1)}',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: AppColors.primaryButtonColor,
      ),
    );
  }

  Future<void> skipToNextYoga(BuildContext context) async {
    if (isAdvancing || !hasNextYogaInRoutine) return;
    isAdvancing = true;
    timerManager.cancelAutoAdvance();
    try {
      final snap = captureSnapshot();
      if (launchArgs.routineId != null) {
        await YogaBlazeRoutineProgress.markCurrentSet(
          args: launchArgs,
          currentYogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
          currentSet: currentSet,
          totalSets: totalSets,
          capturedHoldTime: snap.holdSeconds,
          capturedElapsedTime: snap.sessionElapsedSeconds,
          capturedAccuracy: snap.effectiveAccuracy,
          forceStatus: 'skipped',
        );
      }
      if (!context.mounted) return;

      final nextName = hasNextYogaInRoutine
          ? launchArgs.allYogaNames[currentYogaIndex + 1]
          : null;

      await YogaBlazeSessionAdvance.goToNextYoga(
        context,
        args: launchArgs,
        currentYogaIndex: currentYogaIndex,
        currentYogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
        currentSet: currentSet,
        totalSets: totalSets,
        requiredSeconds: requiredSeconds,
        skipHoldCheck: true,
        skipRoutineMark: true,
      );

      if (context.mounted && nextName != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Skipped — now on $nextName'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.primaryButtonColor,
          ),
        );
      }
    } finally {
      isAdvancing = false;
    }
  }

  /// Previous set on same yoga, or previous yoga in routine.
  Future<void> goToPrevious(BuildContext context) async {
    if (isAdvancing) return;

    if (currentSet > 1) {
      currentSet--;
      timerManager.resetSessionElapsed();
      Calculation.resetState(keepDartLogic: true);
      timerManager.resetHoldTimer();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Set $currentSet of $totalSets'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.blue,
          ),
        );
      }
      return;
    }

    if (currentYogaIndex <= 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This is the first yoga in the routine'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    isAdvancing = true;
    try {
      final snap = captureSnapshot();
      await YogaBlazeRoutineProgress.markCurrentSet(
        args: launchArgs,
        currentYogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
        currentSet: currentSet,
        totalSets: totalSets,
        capturedHoldTime: snap.holdSeconds,
        capturedElapsedTime: snap.sessionElapsedSeconds,
        capturedAccuracy: snap.effectiveAccuracy,
        forceStatus: 'exceeded',
      );
      if (!context.mounted) return;

      await YogaBlazeSessionAdvance.goToPreviousYoga(
        context,
        args: launchArgs,
        previousYogaIndex: currentYogaIndex - 1,
      );
    } finally {
      isAdvancing = false;
    }
  }

  void checkSequenceNaturalComplete(
    BuildContext context, {
    VoidCallback? onUiChanged,
  }) {
    if (sequenceCompleteUiShown ||
        !YogaSequenceRuntime.isActiveSession ||
        !Calculation.isSequenceSessionFinished()) {
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted || sequenceCompleteUiShown) return;
      unawaited(
        onSequenceSessionComplete(context).whenComplete(() {
          onUiChanged?.call();
        }),
      );
    });
  }

  /// Legacy [_onSequenceSessionComplete].
  Future<void> onSequenceSessionComplete(
    BuildContext context, {
    bool skippedLastStep = false,
  }) async {
    if (sequenceCompleteUiShown || isAdvancing) return;
    isAdvancing = true;
    sequenceCompleteUiShown = true;
    timerManager.cancelAutoAdvance();
    try {
      await YogaBlazeSessionSubmit.submitCurrentYogaData(
        args: launchArgs,
        yogaIndex: currentYogaIndex,
        yogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
        session: this,
      );
      if (!context.mounted) return;

      if (hasNextYogaInRoutine) {
        sequenceAwaitingNextYoga = true;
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
    } finally {
      isAdvancing = false;
    }
  }

  Future<void> advanceAfterSequenceComplete(
    BuildContext context, {
    Future<void> Function(BuildContext context)? onRoutineComplete,
  }) async {
    if (!sequenceAwaitingNextYoga) return;
    sequenceAwaitingNextYoga = false;
    sequenceCompleteUiShown = false;

    await YogaBlazeSessionAdvance.goToNextYoga(
      context,
      args: launchArgs,
      currentYogaIndex: currentYogaIndex,
      currentYogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
      currentSet: currentSet,
      totalSets: totalSets,
      requiredSeconds: requiredSeconds,
      skipHoldCheck: true,
      onRoutineComplete: onRoutineComplete,
    );
  }

  Future<void> advanceAfterHoldMet(
    BuildContext context, {
    Future<void> Function(BuildContext context)? onRoutineComplete,
  }) async {
    if (sequenceAwaitingNextYoga) {
      await advanceAfterSequenceComplete(
        context,
        onRoutineComplete: onRoutineComplete,
      );
      return;
    }

    if (currentSet < totalSets) {
      final snap = captureSnapshot();
      await YogaBlazeRoutineProgress.markCurrentSet(
        args: launchArgs,
        currentYogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
        currentSet: currentSet,
        totalSets: totalSets,
        capturedHoldTime: snap.holdSeconds,
        capturedElapsedTime: snap.sessionElapsedSeconds,
        capturedAccuracy: snap.effectiveAccuracy,
      );
      await YogaBlazeSessionAdvance.advanceToNextSet(
        args: launchArgs,
        currentYogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
        currentSet: currentSet,
        totalSets: totalSets,
      );
      currentSet++;
      timerManager.resetSessionElapsed();
      return;
    }

    await YogaBlazeSessionAdvance.goToNextYoga(
      context,
      args: launchArgs,
      currentYogaIndex: currentYogaIndex,
      currentYogaId: launchArgs.yogaId ?? launchArgs.yogaCodeId,
      currentSet: currentSet,
      totalSets: totalSets,
      requiredSeconds: requiredSeconds,
      skipHoldCheck: true,
      onRoutineComplete: onRoutineComplete,
    );
  }
}
