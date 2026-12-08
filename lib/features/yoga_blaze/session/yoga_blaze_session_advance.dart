import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../yoga/camera_view/controllers/camera_view_controller.dart';
import '../../yoga/camera_view/services/camera_api_service.dart';
import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_calculation/calculation_controller.dart';
import '../../yoga/yoga_calculation/calculation_service.dart';
import '../../yoga/yoga_sequence/yoga_sequence_config.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import 'yoga_blaze_activity_logger.dart';
import '../ui/yoga_pose_reference_image.dart';
import '../view/yoga_blaze_practice_screen.dart';

/// Submit session stats and open the next pose (new screen — camera code unchanged).
class YogaBlazeSessionAdvance {
  YogaBlazeSessionAdvance._();

  static Future<void> goToNextYoga(
    BuildContext context, {
    required YogaExerciseLaunchArgs args,
    required int currentYogaIndex,
    int? currentYogaId,
    required int currentSet,
    required int totalSets,
    required int requiredSeconds,
    bool skipHoldCheck = false,
  }) async {
    final hold = Calculation.timer.elapsed.inSeconds;
    if (!skipHoldCheck &&
        !YogaSequenceRuntime.isActiveSession &&
        (hold < requiredSeconds || Calculation.maxAccuracy < 65)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Hold the pose correctly for $requiredSeconds seconds with 65%+ accuracy',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (currentSet < totalSets) {
      return;
    }

    await _submitYogaActivity(
      args: args,
      yogaIndex: currentYogaIndex,
      yogaId: currentYogaId,
    );
    await _markSetIfRoutine(args, currentYogaId: currentYogaId);

    final nextIndex = currentYogaIndex + 1;
    if (nextIndex >= args.allYogaNames.length) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Routine complete — great work!'),
            duration: Duration(seconds: 3),
          ),
        );
        Navigator.of(context).pop();
      }
      return;
    }

    final nextName = args.allYogaNames[nextIndex];
    final api = Get.find<CameraApiService>();
    final yogaData = await api.getYogaDetailsByName(nextName);
    final nextCodeId = yogaData?['yoga_code_id'] as int? ??
        yogaData?['id'] as int? ??
        args.yogaCodeId;
    if (nextCodeId == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load next yoga: $nextName')),
        );
      }
      return;
    }

    if (!Get.isRegistered<CalculationController>() ||
        !Get.isRegistered<CalculationService>()) {
      return;
    }
    final calcCtrl = Get.find<CalculationController>();
    final result = await calcCtrl.getYogaLogicCode(
      yogaCodeId: nextCodeId,
      forceRefresh: true,
    );
    final code = result?['dartLogicCode']?.toString() ?? '';
    if (code.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load yoga logic for next pose')),
        );
      }
      return;
    }

    Calculation.resetState();
    await Calculation.preloadLogicAsync(
      dartLogicCode: code,
      expectedHash: result?['expectedHash']?.toString() ?? '',
    );

    final nextTitle =
        yogaData?['title']?.toString().trim().isNotEmpty == true
            ? yogaData!['title'].toString()
            : nextName;
    final imgRaw = yogaData?['imagePath'] ??
        yogaData?['image_url'] ??
        yogaData?['image_path'] ??
        args.imgPath;
    final sequence = yogaData != null
        ? YogaSequenceConfig.fromYogaMap(yogaData)
        : args.sequenceConfig;

    YogaSequenceRuntime.configure(sequence);
    YogaSequenceRuntime.setCoverImagePathForActivity(
      resolveYogaPoseImageUrl(imgRaw?.toString() ?? ''),
    );

    final nextArgs = YogaExerciseLaunchArgs(
      title: nextTitle,
      imgPath: imgRaw?.toString() ?? args.imgPath,
      metValue: (yogaData?['met_value'] ?? yogaData?['metValue'] ?? args.metValue)
              is num
          ? ((yogaData?['met_value'] ?? yogaData?['metValue'] ?? args.metValue)
                  as num)
              .toDouble()
          : args.metValue,
      allYogaNames: args.allYogaNames,
      routineId: args.routineId,
      yogaId: nextCodeId,
      yogaCodeId: nextCodeId,
      categoryId: args.categoryId,
      sets: args.sets,
      seconds: args.seconds,
      initialYogaIndex: nextIndex,
      sequenceConfig: sequence,
    );

    if (!context.mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => YogaBlazePracticeScreen.fromLaunchArgs(
          nextArgs,
          yogaCodeId: nextCodeId,
          initialYogaIndex: nextIndex,
          initialSet: 1,
          initialYogaId: nextCodeId,
        ),
      ),
    );
  }

  static Future<void> _submitYogaActivity({
    required YogaExerciseLaunchArgs args,
    required int yogaIndex,
    int? yogaId,
  }) async {
    if (!Get.isRegistered<CameraViewController>()) return;
    final userId = Globals.sharedPreferences.getString('user_id') ?? '';
    if (userId.isEmpty) return;

    final holdTime = Calculation.timer.elapsed.inSeconds;
    final accuracy = Calculation.maxAccuracy;
    if (holdTime < 1 && accuracy < 1) return;

    final weight = Globals.sharedPreferences.getDouble('weight') ?? 70.0;
    final calories = (args.metValue * weight * holdTime) / 3600;
    final yogaName = args.allYogaNames.length > yogaIndex
        ? args.allYogaNames[yogaIndex]
        : args.title;

    final camCtrl = Get.find<CameraViewController>();
    final localTs = TimezoneUtils.localTimestampString();
    final payload = {
      'user_id': userId,
      'date': TimezoneUtils.localDateString(),
      'timezone': TimezoneUtils.deviceTz(),
      'timestamp': localTs,
      'client_local_time': localTs,
      'timestamp_is_local': true,
      if (yogaId != null) 'yoga_id': yogaId,
      'yogaName': yogaName,
      'totalTime': holdTime,
      'accuracy': accuracy,
      'holdTime': holdTime,
      'calories': calories,
    };

    final ok = await camCtrl.submitYogaData(URIConstants.yogadata, payload);
    if (ok) {
      YogaBlazeActivityLogger.markSessionSubmitted(args);
    }
  }

  /// Marks routine progress, resets hold timer — same yoga, next set (no camera restart).
  static Future<void> advanceToNextSet({
    required YogaExerciseLaunchArgs args,
    int? currentYogaId,
  }) async {
    await _markSetIfRoutine(args, currentYogaId: currentYogaId);
    Calculation.resetState(keepDartLogic: true);
    Calculation.timer
      ..stop()
      ..reset();
  }

  static Future<void> _markSetIfRoutine(
    YogaExerciseLaunchArgs args, {
    int? currentYogaId,
  }) async {
    if (args.routineId == null || !Get.isRegistered<CameraViewController>()) {
      return;
    }
    final userId = Globals.sharedPreferences.getString('user_id') ?? '';
    final yogaId = currentYogaId ?? args.yogaId ?? args.yogaCodeId;
    if (userId.isEmpty || yogaId == null) return;

    final hold = Calculation.timer.elapsed.inSeconds;
    final acc = math.max(Calculation.maxAccuracy, Calculation.accuracy).toDouble();
    final weight = Globals.sharedPreferences.getDouble('weight') ?? 70.0;
    final calories = (args.metValue * weight * hold) / 3600;

    final ctrl = Get.find<CameraViewController>();
    await ctrl.markYogaInRoutine(
      userId: userId,
      routineId: args.routineId!,
      yogaId: yogaId,
      categoryId: args.categoryId,
      holdTime: hold,
      accuracy: acc,
      calories: calories,
      requiredSeconds: args.seconds,
      achievedSeconds: hold,
      completionStatus: 'exceeded',
    );
  }
}