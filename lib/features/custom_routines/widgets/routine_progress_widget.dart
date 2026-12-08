// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/config/globals.dart';
import '../../../styles/themes/app_colors.dart';
import '../../yoga/camera_view/controllers/camera_view_controller.dart';
import '../../yoga/camera_view/services/routine_progress_service.dart';

class RoutineProgressController extends GetxController {
  final int routineId;
  final String routineName;
  final List<Map<String, dynamic>> yogaList;

  RoutineProgressController({
    required this.routineId,
    required this.routineName,
    required this.yogaList,
  });

  final progressData = Rxn<Map<String, dynamic>>();
  final isLoading = true.obs;
  String? _userId;

  Future<void> load() async {
    _userId = Globals.sharedPreferences.getString('user_id');
    await fetchProgress();
  }

  Future<void> fetchProgress() async {
    if (_userId == null) {
      isLoading.value = false;
      return;
    }
    try {
      final progressService = Get.find<RoutineProgressService>();
      final todayStr = TimezoneUtils.localDateString();
      final data = await progressService.getRoutineRecords(
        _userId!,
        routineId,
        date: todayStr,
        tz: TimezoneUtils.deviceTz(),
      );
      progressData.value = data;
    } catch (e) {
      debugPrint('Error fetching routine progress: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> toggleYogaCompletion(
      int yogaId, bool currentlyCompleted, int? categoryId) async {
    if (_userId == null) return false;
    try {
      final camCtrl = Get.find<CameraViewController>();
      final success = await camCtrl.toggleYogaCompletion(
        userId: _userId!,
        routineId: routineId,
        yogaId: yogaId,
        currentlyCompleted: currentlyCompleted,
        categoryId: categoryId,
      );
      if (success) await fetchProgress();
      return success;
    } catch (e) {
      debugPrint('Error toggling yoga completion: $e');
      return false;
    }
  }
}

class RoutineProgressWidget extends StatelessWidget {
  final int routineId;
  final String routineName;
  final List<Map<String, dynamic>> yogaList;

  const RoutineProgressWidget({
    super.key,
    required this.routineId,
    required this.routineName,
    required this.yogaList,
  });

  RoutineProgressController get _ctrl {
    final tag = 'routine-progress-$routineId';
    if (Get.isRegistered<RoutineProgressController>(tag: tag)) {
      return Get.find<RoutineProgressController>(tag: tag);
    }
    final c = Get.put(
      RoutineProgressController(
        routineId: routineId,
        routineName: routineName,
        yogaList: yogaList,
      ),
      tag: tag,
    );
    c.load();
    return c;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _ctrl;
    return Obx(() {
      if (ctrl.isLoading.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(color: AppColors.darkTeal),
          ),
        );
      }
      if (ctrl.progressData.value == null) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Unable to load progress data'),
        );
      }

      final data = ctrl.progressData.value!;
      final totalPoses = data['total_poses'] ?? 0;
      final completedPoses = data['completed_poses'] ?? 0;
      final percentage = data['completion_percentage'] ?? 0.0;
      final yogaProgress = data['yoga_progress'] as List? ?? [];

      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.tealStart, AppColors.tealMid],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        routineName,
                        style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      '$completedPoses/$totalPoses',
                      style: const TextStyle(
                          color: AppColors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: (percentage as num).toDouble() / 100,
                  minHeight: 8,
                  backgroundColor: AppColors.white.withValues(alpha: 0.3),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...yogaProgress.map((y) {
            final yogaId = y['yoga_id'] as int?;
            final categoryId = y['category_id'] as int?;
            final completed = y['completed'] == true;
            return Card(
              child: ListTile(
                leading: Icon(
                  completed ? Icons.check_circle : Icons.play_circle_outline,
                  color: completed ? AppColors.green : AppColors.darkTeal,
                ),
                title: Text('Yoga ID: ${y['yoga_id']}'),
                subtitle: Text('${y['sets'] ?? 0} sets • ${y['seconds'] ?? 0}s'),
                onTap: yogaId == null
                    ? null
                    : () async {
                        final ok = await ctrl.toggleYogaCompletion(
                          yogaId,
                          completed,
                          categoryId,
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? (completed
                                      ? 'Yoga unmarked as completed'
                                      : 'Yoga marked as completed!')
                                  : 'Failed to update completion status',
                            ),
                            backgroundColor: ok
                                ? (completed
                                    ? AppColors.orange
                                    : AppColors.green)
                                : AppColors.red,
                          ),
                        );
                      },
              ),
            );
          }),
        ],
      );
    });
  }
}
