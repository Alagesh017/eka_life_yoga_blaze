import 'dart:math' as math;

import 'package:get/get.dart';

import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../yoga/bindings/yoga_bindings.dart';
import '../../yoga/camera_view/controllers/camera_view_controller.dart';
import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../home_screen/controller/home_controller.dart';

/// Logs yoga tries to activity (partial sessions), not only full completion.
class YogaBlazeActivityLogger {
  YogaBlazeActivityLogger._();

  static final Set<String> _loggedSessionKeys = {};

  static String _sessionKey(YogaExerciseLaunchArgs args) {
    return '${args.yogaCodeId ?? args.yogaId}-${args.title}-${args.initialYogaIndex}';
  }

  /// Call when user leaves the camera after the session actually started.
  static Future<void> logAttemptOnExit({
    required YogaExerciseLaunchArgs args,
    int? yogaId,
    bool force = false,
  }) async {
    final key = _sessionKey(args);
    if (!force && _loggedSessionKeys.contains(key)) return;

    if (!Get.isRegistered<CameraViewController>()) {
      YogaBindings.registerServices();
      YogaBindings.registerControllers();
    }
    if (!Get.isRegistered<CameraViewController>()) return;

    final userId = Globals.sharedPreferences.getString('user_id') ?? '';
    if (userId.isEmpty) return;

    final elapsed = Calculation.timer.elapsed.inSeconds;
    final peak = Calculation.maxAccuracy;
    final live = Calculation.accuracy;
    final accuracy = math.max(peak, live);

    final holdTime = math.max(elapsed, accuracy > 0 ? 1 : 0);
    final totalTime = math.max(elapsed, 1);

    final weight = Globals.sharedPreferences.getDouble('weight') ?? 70.0;
    final calories = (args.metValue * weight * holdTime) / 3600;

    final yogaIndex = args.initialYogaIndex;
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
      'totalTime': totalTime,
      'accuracy': accuracy,
      'holdTime': holdTime,
      'calories': calories,
      'completion_status': accuracy >= 65 && elapsed >= (args.seconds ?? 20)
          ? 'completed'
          : 'partial',
    };

    final ok = await camCtrl.submitYogaData(URIConstants.yogadata, payload);
    if (ok) {
      _loggedSessionKeys.add(key);
      if (Get.isRegistered<HomeController>()) {
        await HomeController.to.refreshOnHomeVisible(force: true);
      }
    }
  }

  static void clearSessionKey(YogaExerciseLaunchArgs args) {
    _loggedSessionKeys.remove(_sessionKey(args));
  }

  static void markSessionSubmitted(YogaExerciseLaunchArgs args) {
    _loggedSessionKeys.add(_sessionKey(args));
  }
}