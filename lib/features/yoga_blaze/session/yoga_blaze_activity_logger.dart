import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../yoga/activity_page/helpers/yoga_activity_refresh.dart';
import '../../yoga/activity_page/helpers/yoga_activity_user_id.dart';
import '../../yoga/camera_view/controllers/camera_view_controller.dart';
import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../home_screen/controller/home_controller.dart';
import 'yoga_session_snapshot.dart';

/// Logs yoga tries to activity (partial sessions), not only full completion.
class YogaBlazeActivityLogger {
  YogaBlazeActivityLogger._();

  static final Set<String> _loggedSessionKeys = {};
  static final Set<String> _loggedEnterKeys = {};

  static String _sessionKey(YogaExerciseLaunchArgs args) {
    return '${args.yogaCodeId ?? args.yogaId}-${args.title}-${args.initialYogaIndex}';
  }

  /// Log as soon as the user opens this yoga on camera (0% accuracy is valid).
  static Future<void> logAttemptOnEnter({
    required YogaExerciseLaunchArgs args,
    int? yogaId,
  }) async {
    final key = 'enter-${_sessionKey(args)}';
    if (_loggedEnterKeys.contains(key)) return;

    if (!Get.isRegistered<CameraViewController>()) {}
    if (!Get.isRegistered<CameraViewController>()) return;

    final userId = resolveYogaActivityUserId();
    if (userId.isEmpty) return;

    final resolvedYogaId =
        yogaId ?? args.yogaCodeId ?? args.yogaId ?? args.resolveYogaCodeId();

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
      if (resolvedYogaId != null) 'yoga_id': resolvedYogaId,
      'yogaName': yogaName,
      'totalTime': 0,
      'accuracy': 0,
      'holdTime': 0,
      'calories': 0.0,
      'completion_status': 'partial',
    };

    final ok = await camCtrl.submitYogaData(URIConstants.yogadata, payload);
    if (ok) {
      _loggedEnterKeys.add(key);
      await _notifySaved();
    } else {
      debugPrint('[YogaBlazeActivityLogger] enter save failed: $yogaName');
    }
  }

  static Future<void> _notifySaved() async {
    YogaActivityRefresh.notifySessionSaved();
    if (Get.isRegistered<HomeController>()) {
      await HomeController.to.refreshOnHomeVisible(force: true);
    }
  }

  /// Call when user leaves the camera after the session actually started.
  static Future<void> logAttemptOnExit({
    required YogaExerciseLaunchArgs args,
    int? yogaId,
    bool force = false,
    YogaSessionSnapshot? snapshot,
  }) async {
    final key = _sessionKey(args);
    if (!force && _loggedSessionKeys.contains(key)) return;

    if (!Get.isRegistered<CameraViewController>()) {}
    if (!Get.isRegistered<CameraViewController>()) return;

    final userId = resolveYogaActivityUserId();
    if (userId.isEmpty) return;

    final resolvedYogaId =
        yogaId ?? args.yogaCodeId ?? args.yogaId ?? args.resolveYogaCodeId();

    final elapsed =
        snapshot?.holdSeconds ?? Calculation.timer.elapsed.inSeconds;
    final peak = snapshot?.maxAccuracy ?? Calculation.maxAccuracy;
    final live = snapshot?.liveAccuracy ?? Calculation.accuracy;
    final accuracy = math.max(peak, live);

    final holdTime = math.max(elapsed, 0);
    final sessionElapsed = snapshot?.sessionElapsedSeconds ?? elapsed;
    final totalTime = math.max(
      sessionElapsed,
      Calculation.timer.isRunning ? 1 : 0,
    );
    final totalForPayload =
        math.max(totalTime, holdTime > 0 || accuracy > 0 ? 1 : 0);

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
      if (resolvedYogaId != null) 'yoga_id': resolvedYogaId,
      'yogaName': yogaName,
      'totalTime': totalForPayload,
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
      await _notifySaved();
    } else {
      debugPrint('[YogaBlazeActivityLogger] exit save failed: $yogaName');
    }
  }

  static void clearSessionKey(YogaExerciseLaunchArgs args) {
    final sk = _sessionKey(args);
    _loggedSessionKeys.remove(sk);
    _loggedEnterKeys.remove('enter-$sk');
  }

  static void markSessionSubmitted(YogaExerciseLaunchArgs args) {
    _loggedSessionKeys.add(_sessionKey(args));
  }
}
