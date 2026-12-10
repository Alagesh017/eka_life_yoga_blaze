import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../step_counter_diagnostics.dart';
import '../step_counter_engine.dart';

/// TYPE_STEP_COUNTER fallback when Health Connect is unavailable.
/// Steps while the app is fully killed are only captured on next open (OS limitation).
class AndroidStepSensorChannel {
  AndroidStepSensorChannel._();

  static const _channel = MethodChannel('com.dce.educer/step_sensor');

  static Future<bool> isStepCounterAvailable() async {
    if (!Platform.isAndroid) return false;
    try {
      final v = await _channel.invokeMethod<bool>('isStepCounterAvailable');
      return v == true;
    } catch (e) {
      StepCounterDiagnostics.log('step sensor availability: $e');
      return false;
    }
  }

  /// Today's steps using cumulative sensor + [StepEngine] baseline math.
  static Future<int> readTodaySteps() async {
    if (!Platform.isAndroid) return 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = await _channel.invokeMethod<int>('readStepCounter');
      if (raw == null) {
        await prefs.reload();
        return prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
      }
      await StepEngine.maintainDailyState(prefs);
      return StepEngine.applyAndroidReading(prefs, raw);
    } catch (e, st) {
      StepCounterDiagnostics.logError('readTodaySteps (sensor)', e, st);
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      return prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    }
  }
}