import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../../app/common/utils/timezone_utils.dart';
import '../services/camera_api_service.dart';
import '../services/routine_progress_service.dart';

class CameraViewController extends GetxController {
  late final CameraApiService apiService;
  late final RoutineProgressService progressService;

  @override
  void onInit() {
    super.onInit();
    apiService = Get.find<CameraApiService>();
    progressService = Get.find<RoutineProgressService>();
  }

  Future<Map<String, dynamic>> postReview(
      String apiUrl, Map<String, dynamic> payload) async {
    return await apiService.postReview(apiUrl, payload);
  }

  Future<bool> submitYogaData(
      String apiUrl, Map<String, dynamic> payload) async {
    return await apiService.postYogaData(apiUrl, payload);
  }

  /// Mark yoga as completed in routine progress
  Future<bool> markYogaInRoutine({
    required String userId,
    required int routineId,
    required int yogaId,
    int? categoryId,
    int? totalTime,
    double? accuracy,
    int? holdTime,
    double? calories,
    int? requiredSets,
    int? achievedSets,
    int? requiredSeconds,
    int? achievedSeconds,
    int? routineCycle,
    bool? allowDuplicate,
    String? completionStatus,
  }) async {
    try {
      // Determine completion status based on required vs achieved seconds
      String status = completionStatus ?? 'completed';
      if (completionStatus == null &&
          requiredSeconds != null &&
          achievedSeconds != null) {
        if (achievedSeconds == requiredSeconds) {
          status = 'completed';
        } else if (achievedSeconds < requiredSeconds) {
          status = 'partial';
        } else {
          status = 'exceeded';
        }
      }

      final payload = {
        'user_id': userId,
        'routine_id': routineId,
        'yoga_id': yogaId,
        if (categoryId != null) 'category_id': categoryId,
        if (totalTime != null) 'total_time': totalTime,
        if (accuracy != null) 'accuracy': accuracy,
        if (holdTime != null) 'hold_time': holdTime,
        if (calories != null) 'calories': calories,
        if (requiredSets != null) 'required_sets': requiredSets,
        if (achievedSets != null) 'achieved_sets': achievedSets,
        if (requiredSeconds != null) 'required_seconds': requiredSeconds,
        if (achievedSeconds != null) 'achieved_seconds': achievedSeconds,
        if (routineCycle != null) 'routine_cycle': routineCycle,
        if (allowDuplicate != null) 'allow_duplicate': allowDuplicate,
        'completion_status': status,
      };

      final localTs = TimezoneUtils.localTimestampString();
      payload['date'] = TimezoneUtils.localDateString();
      payload['timezone'] = TimezoneUtils.deviceTz();
      payload['timestamp'] = localTs;
      payload['client_local_time'] = localTs;
      payload['completed_at'] = localTs;
      payload['timestamp_is_local'] = true;

      final res = await progressService.markYogaCompleted(payload);

      if (res['error'] != null) return false;
      return res['status'] == 'success';
    } catch (e, stackTrace) {
      debugPrint(' Error in markYogaInRoutine: $e');
      debugPrint('Stack trace: $stackTrace');
      return false;
    }
  }

  /// Toggle yoga completion status
  Future<bool> toggleYogaCompletion({
    required String userId,
    required int routineId,
    required int yogaId,
    required bool currentlyCompleted,
    int? categoryId,
  }) async {
    try {
      if (currentlyCompleted) {
        // Remove completion
        await progressService.removeYogaCompletion(userId, routineId, yogaId);
      } else {
        // Mark as completed
        final payload = {
          'user_id': userId,
          'routine_id': routineId,
          'yoga_id': yogaId,
          if (categoryId != null) 'category_id': categoryId,
        };
        await progressService.markYogaCompleted(payload);
      }
      return true;
    } catch (e) {
      return false;
    }
  }
}
