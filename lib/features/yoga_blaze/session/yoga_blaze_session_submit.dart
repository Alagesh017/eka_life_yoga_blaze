import 'dart:math' as math;

import 'package:get/get.dart';

import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../home_screen/controller/home_controller.dart';
import '../../yoga/activity_page/helpers/yoga_activity_refresh.dart';
import '../../yoga/activity_page/helpers/yoga_activity_user_id.dart';
import '../../yoga/camera_view/controllers/camera_view_controller.dart';
import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import '../../../app/core/config/globals.dart';
import 'yoga_session_manager.dart';

/// Legacy [CameraView._submitCurrentYogaData] parity for Blaze sessions.
abstract final class YogaBlazeSessionSubmit {
  static final Set<String> _submittedKeys = {};

  static void clearSubmissionFor(YogaExerciseLaunchArgs args) {
    _submittedKeys.remove(_key(args));
  }

  static String _key(YogaExerciseLaunchArgs args) =>
      '${args.yogaCodeId}-${args.initialYogaIndex}-${args.title}';

  static Future<bool> submitCurrentYogaData({
    required YogaExerciseLaunchArgs args,
    required int yogaIndex,
    int? yogaId,
    required YogaSessionManager session,
  }) async {
    final userId = resolveYogaActivityUserId();
    if (userId.isEmpty) return false;

    final key = _key(args);
    if (_submittedKeys.contains(key)) {
      return false;
    }

    final snap = session.captureSnapshot();
    var totalTime = session.lastSetAlreadyAccumulated
        ? session.cumulativeElapsedTime
        : session.cumulativeElapsedTime + snap.sessionElapsedSeconds;
    var holdTime = session.lastSetAlreadyAccumulated
        ? session.cumulativeHoldTime
        : session.cumulativeHoldTime + snap.holdSeconds;
    var peakAccuracy = session.lastSetAlreadyAccumulated
        ? session.maxAccuracyAcrossSets
        : math.max(snap.effectiveAccuracy, session.maxAccuracyAcrossSets);
    final accuracy = math.max(peakAccuracy, Calculation.maxAccuracy);

    final seqFields = YogaSequenceRuntime.activityExtras();
    final isSequenceSubmit = seqFields.isNotEmpty;

    var submitTotalTime = totalTime;
    var submitHoldTime = holdTime;
    var submitAccuracy = accuracy;

    if (isSequenceSubmit) {
      submitHoldTime = YogaSequenceRuntime.sessionHoldSeconds();
      submitAccuracy = YogaSequenceRuntime.sessionAverageAccuracy();
      if (submitTotalTime < 1) {
        submitTotalTime =
            submitHoldTime > 0 ? submitHoldTime : snap.sessionElapsedSeconds;
      }
    } else if (submitHoldTime < 1 && submitAccuracy > 0) {
      submitHoldTime = math.max(1, snap.holdSeconds);
    }

    final hasMeaningfulStats = isSequenceSubmit ||
        submitHoldTime > 0 ||
        submitTotalTime > 0 ||
        submitAccuracy > 0;
    if (!hasMeaningfulStats) return false;

    final yogaName = args.allYogaNames.length > yogaIndex
        ? args.allYogaNames[yogaIndex]
        : args.title;

    final weight = Globals.sharedPreferences.getDouble('weight') ?? 70.0;
    final met = args.metValue;
    final calories = (met * weight * submitHoldTime) / 3600;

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
      'totalTime': submitTotalTime,
      'accuracy': submitAccuracy,
      'holdTime': submitHoldTime,
      'calories': calories,
      ...seqFields,
    };

    if (!Get.isRegistered<CameraViewController>()) return false;
    final ok = await Get.find<CameraViewController>().submitYogaData(
      URIConstants.yogadata,
      payload,
    );

    if (ok) {
      _submittedKeys.add(key);
      YogaActivityRefresh.notifySessionSaved();
      if (Get.isRegistered<HomeController>()) {
        await HomeController.to.refreshOnHomeVisible(force: true);
      }
    }
    return ok;
  }
}
