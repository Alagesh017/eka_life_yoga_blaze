import 'package:flutter/material.dart';

import '../../../../app/core/config/yoga_test_mode.dart';
import '../../widgets/dialogs/partial_resume_dialog.dart';
import 'routine_today_progress_helper.dart';

/// Guards pose start: partial continue (env-limited per day), incomplete lock.
class PoseStartFlowHelper {
  PoseStartFlowHelper._();

  static Future<bool> ensureCanStartPose({
    required BuildContext context,
    required int routineId,
    required Map<String, dynamic> scheduledPose,
    required List<Map<String, dynamic>> recordYogas,
    double? accuracyOverride,
  }) async {
    if (YogaTestMode.enabled) return true;

    final summary = RoutineTodayProgressHelper.summarizePoseDayProgress(
      scheduledPose: scheduledPose,
      recordYogas: recordYogas,
      routineId: routineId,
      accuracyOverride: accuracyOverride,
    );

    if (summary.isFullyDone) {
      return false;
    }

    if (summary.partialContinueExhausted) {
      await _showIncompleteBlocked(context, summary);
      return false;
    }

    if (summary.canResumePartial) {
      final name = RoutineTodayProgressHelper.poseDisplayName(scheduledPose);
      final proceed = await PartialResumeDialog.show(
        context,
        poseName: name,
        summary: summary,
      );
      if (!proceed) return false;

      final yogaId = scheduledPose['yoga_id'];
      final id = yogaId is int ? yogaId : int.tryParse('$yogaId');
      await RoutineTodayProgressHelper.incrementPartialContinueAttempt(
        routineId,
        id,
      );
    }

    return true;
  }

  static Future<void> _showIncompleteBlocked(
    BuildContext context,
    PoseDayProgressSummary summary,
  ) async {
    final pct = summary.timePercent.round();
    final accuracy = summary.accuracyPercent?.round();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Pose incomplete for today'),
        content: Text(
          'You used all ${RoutineTodayProgressHelper.maxPartialContinueAttempts()} '
          'continue tries for this pose today ($pct% hold'
          '${accuracy != null ? ', $accuracy% accuracy' : ''}). '
          'Come back tomorrow or finish other poses in your routine.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
