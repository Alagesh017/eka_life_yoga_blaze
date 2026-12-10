import 'dart:async';
import 'dart:io';

import 'package:pedometer_2/pedometer_2.dart' as p2;
import 'package:shared_preferences/shared_preferences.dart';

import '../step_counter_diagnostics.dart';
import '../step_counter_engine.dart';

/// Live TYPE_STEP_COUNTER deltas via plugin stream (instant UI updates).
class AndroidPedometerLiveSource {
  AndroidPedometerLiveSource._();

  static final p2.Pedometer _pedometer = p2.Pedometer();

  static Future<bool> isAvailable() async {
    if (!Platform.isAndroid) return false;
    try {
      await _pedometer.stepCountStream().first.timeout(
            const Duration(seconds: 8),
          );
      return true;
    } catch (_) {
      return false;
    }
  }

  static Stream<int> watchTodaySteps() async* {
    if (!Platform.isAndroid) return;
    await for (final raw in _pedometer.stepCountStream()) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await StepEngine.maintainDailyState(prefs);
        final today = await StepEngine.applyAndroidReading(prefs, raw);
        yield today;
      } catch (e, st) {
        StepCounterDiagnostics.logError('live sensor today', e, st);
      }
    }
  }
}