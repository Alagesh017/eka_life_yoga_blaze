import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../app/core/config/yoga_test_mode.dart';
import '../../../yoga/camera_view/services/routine_progress_service.dart';
import 'pose_start_flow_helper.dart';
/// Fetches today's records then runs [PoseStartFlowHelper] (5 continue tries / day).
abstract final class YogaPoseRoutineStartGuard {
  static Future<bool> ensureCanStart({
    required BuildContext context,
    required int routineId,
    required Map<String, dynamic> scheduledPose,
  }) async {
    final isTest = Globals.sharedPreferences.getBool('is_test_user') ?? false;
    if (isTest || YogaTestMode.enabled) return true;

    final userId = Globals.sharedPreferences.getString('user_id') ?? '';
    if (userId.isEmpty) return true;

    try {
      if (!Get.isRegistered<RoutineProgressService>()) return true;
      final data = await Get.find<RoutineProgressService>().getRoutineRecords(
        userId,
        routineId,
        date: TimezoneUtils.localDateString(),
        tz: TimezoneUtils.deviceTz(),
      );
      final recordYogas =
          List<Map<String, dynamic>>.from(data['yogas'] as List? ?? []);
      if (!context.mounted) return false;
      return PoseStartFlowHelper.ensureCanStartPose(
        context: context,
        routineId: routineId,
        scheduledPose: scheduledPose,
        recordYogas: recordYogas,
      );
    } catch (_) {
      return true;
    }
  }

  static Map<String, dynamic> scheduledPoseFromDetail({
    required int? yogaId,
    required int sets,
    required int seconds,
    String? yogaName,
    int? categoryId,
    int? yogaCodeId,
  }) {
    return {
      if (yogaId != null) 'yoga_id': yogaId,
      'sets': sets,
      'seconds': seconds,
      if (yogaName != null) 'yoga_name': yogaName,
      if (categoryId != null) 'category_id': categoryId,
      if (yogaCodeId != null) 'yoga_code_id': yogaCodeId,
    };
  }
}