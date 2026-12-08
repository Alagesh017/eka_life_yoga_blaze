// lib/features/yoga/home/controller/routine_progress_controller.dart

// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/common/utils/timezone_utils.dart';
import '../../../styles/themes/app_colors.dart';
import '../../yoga/camera_view/services/routine_progress_service.dart';
import '../widgets/dialogs/partial_completion_dialog.dart';
import '../widgets/dialogs/cycle_complete_dialog.dart';
import '../widgets/dialogs/continue_or_fresh_dialog.dart';
import '../widgets/dialogs/routine_switch_dialog.dart';

class RoutineProgressController extends GetxController {
  final RoutineProgressService _progressService =
      Get.find<RoutineProgressService>();

  // Observable state
  final RxInt currentCycle = 1.obs;
  final RxBool isLoading = false.obs;
  final RxString userId = ''.obs;
  final RxInt activeRoutineId = 0.obs;

  @override
  void onInit() {
    super.onInit();
    _loadUserId();
  }

  void _loadUserId() {
    final id = Globals.sharedPreferences.getString('user_id') ??
        Globals.sharedPreferences.getString('uid') ??
        Globals.sharedPreferences.getString('userId') ??
        '';
    userId.value = id;
  }

  // ========== STEP 1: Mark Yoga Completion with Partial Support ==========

  /// Mark a yoga pose as completed with partial tracking support
  Future<Map<String, dynamic>?> markYogaWithPartialSupport({
    required BuildContext context,
    required int routineId,
    required int yogaId,
    required int categoryId,
    required int requiredSeconds,
    required int achievedSeconds,
    double? accuracy,
    int? totalTime,
  }) async {
    try {
      // Get current cycle first
      final cycle = await getCurrentCycleStatus(routineId);
      final routineCycle = cycle['current_cycle'] ?? 1;

      final localTs = TimezoneUtils.localTimestampString();
      final payload = {
        'user_id': userId.value,
        'routine_id': routineId,
        'yoga_id': yogaId,
        'category_id': categoryId,
        'routine_cycle': routineCycle,
        'required_seconds': requiredSeconds,
        'achieved_seconds': achievedSeconds,
        if (accuracy != null) 'accuracy': accuracy,
        if (totalTime != null) 'total_time': totalTime,
        'date': TimezoneUtils.localDateString(),
        'timezone': TimezoneUtils.deviceTz(),
        'timestamp': localTs,
        'client_local_time': localTs,
        'completed_at': localTs,
        'timestamp_is_local': true,
      };

      final result = await _progressService.markYogaCompleted(payload);
      final data = result['data'];
      final status = data['completion_status'];

      // Handle completion status
      if (status == 'partial') {
        await _showPartialCompletionDialog(context, data);
        return result;
      } else if (status == 'complete' || status == 'exceeded') {
        _showSuccessSnackbar(context, 'Yoga completed! ✓');

        // Check if cycle is now complete
        await _checkCycleCompletion(context, routineId);
        return result;
      }

      return result;
    } catch (e) {
      _showErrorSnackbar(context, 'Failed to mark completion');
      return null;
    }
  }

  Future<void> _showPartialCompletionDialog(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    await showDialog(
      context: context,
      builder: (context) => PartialCompletionDialog(
        achievedSeconds: data['achieved_seconds'] ?? 0,
        requiredSeconds: data['required_seconds'] ?? 0,
        onRetry: () => Navigator.pop(context, 'retry'),
        onContinue: () => Navigator.pop(context, 'continue'),
      ),
    );
  }

  // ========== STEP 2: Check Cycle Status ==========

  /// Get current cycle status for a routine
  Future<Map<String, dynamic>> getCurrentCycleStatus(int routineId) async {
    try {
      final result =
          await _progressService.getCurrentCycle(userId.value, routineId);
      currentCycle.value = result['current_cycle'] ?? 1;
      return result;
    } catch (e) {
      return {
        'current_cycle': 1,
        'is_cycle_complete': false,
        'completed_poses_in_cycle': 0,
        'total_poses': 0,
      };
    }
  }

  /// Check if cycle is complete and show celebration dialog
  Future<void> _checkCycleCompletion(
      BuildContext context, int routineId) async {
    final cycle = await getCurrentCycleStatus(routineId);

    if (cycle['is_cycle_complete'] == true) {
      final choice = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) => CycleCompleteDialog(
          cycleNumber: cycle['current_cycle'] ?? 1,
          totalPoses: cycle['total_poses'] ?? 0,
          onLater: () => Navigator.pop(context, 'later'),
          onStartNew: () => Navigator.pop(context, 'new'),
        ),
      );

      if (choice == 'new') {
        await startNewCycle(context, routineId);
      }
    }
  }

  /// Start a new cycle for a routine
  Future<void> startNewCycle(BuildContext context, int routineId) async {
    try {
      isLoading.value = true;
      final result =
          await _progressService.startNewCycle(userId.value, routineId);
      currentCycle.value = result['new_cycle'] ?? currentCycle.value + 1;

      _showSuccessSnackbar(
          context, 'Started Cycle ${currentCycle.value}! Let\'s go! 🚀');

      // Trigger UI refresh
      update();
    } catch (e) {
      _showErrorSnackbar(context, 'Failed to start new cycle');
    } finally {
      isLoading.value = false;
    }
  }

  // ========== STEP 3: Detect Routine Switch ==========

  /// Check if switching routines and show warning if needed
  Future<bool> checkAndHandleRoutineSwitch({
    required BuildContext context,
    required int newRoutineId,
  }) async {
    try {
      final switchInfo = await _progressService.checkRoutineSwitch(
        userId.value,
        newRoutineId,
      );

      // If switching from incomplete routine, show warning
      if (switchInfo['is_switch'] == true &&
          switchInfo['previous_is_complete'] == false) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => RoutineSwitchDialog(
            previousRoutineName:
                switchInfo['previous_routine_name'] ?? 'Previous Routine',
            completedPoses: switchInfo['previous_completed_poses'] ?? 0,
            totalPoses: switchInfo['previous_total_poses'] ?? 0,
            onCancel: () => Navigator.pop(context, false),
            onConfirm: () => Navigator.pop(context, true),
          ),
        );

        if (confirm != true) {
          return false; // User cancelled the switch
        }
      }

      // Set as active routine
      await _progressService.setActiveRoutine(userId.value, newRoutineId);
      activeRoutineId.value = newRoutineId;
      return true;
    } catch (e) {
      return true; // Allow navigation on error
    }
  }

  // ========== STEP 4: Show "Continue or Fresh" Dialog ==========

  /// Check if routine has incomplete progress and show continue/fresh dialog
  Future<String?> checkProgressAndShowDialog({
    required BuildContext context,
    required int routineId,
  }) async {
    try {
      final cycle = await getCurrentCycleStatus(routineId);

      // Check if has incomplete progress
      bool hasIncomplete = cycle['is_cycle_complete'] == false &&
          (cycle['completed_poses_in_cycle'] ?? 0) > 0;

      if (!hasIncomplete) {
        return null; // No dialog needed, load normally
      }

      // Show "Continue or Fresh" dialog
      final choice = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) => ContinueOrFreshDialog(
          cycleNumber: cycle['current_cycle'] ?? 1,
          completedPoses: cycle['completed_poses_in_cycle'] ?? 0,
          totalPoses: cycle['total_poses'] ?? 0,
          completionPercentage: cycle['completion_percentage'] ?? 0.0,
          onFresh: () => Navigator.pop(context, 'fresh'),
          onContinue: () => Navigator.pop(context, 'continue'),
        ),
      );

      // Handle choice
      if (choice == 'fresh') {
        await startNewCycle(context, routineId);
      }

      return choice;
    } catch (e) {
      return null;
    }
  }

  // ========== STEP 5: Get Incomplete Routines ==========

  /// Get all incomplete routines for home screen display
  Future<List<Map<String, dynamic>>> getIncompleteRoutines() async {
    try {
      return await _progressService.getIncompleteRoutines(userId.value);
    } catch (e) {
      return [];
    }
  }

  // ========== Helper Methods ==========

  void _showSuccessSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
