import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:pedometer_2/pedometer_2.dart' as p2;
import 'package:shared_preferences/shared_preferences.dart';

import 'android_step_sensor_hub.dart';
import 'step_counter_engine.dart';
import 'step_counter_permissions.dart';

/// One interface, two implementations. The UI / services only talk to this.
abstract class StepTracker {
  factory StepTracker() =>
      Platform.isIOS ? IosStepTracker() : AndroidStepTracker();

  Future<int> getTodaySteps();
  Stream<int> watchTodaySteps();
}

// ─────────────────────────────── ANDROID ────────────────────────────────────
class AndroidStepTracker implements StepTracker {
  final AndroidStepSensorHub _hub = AndroidStepSensorHub.instance;

  @override
  Stream<int> watchTodaySteps() async* {
    if (!await StepCounterPermissions.isActivityGranted()) {
      yield await _cachedSteps();
      return;
    }

    await _hub.ensureListening();
    final cached = await _cachedSteps();
    if (cached > 0) yield cached;

    yield* _hub.todayStepsStream;
  }

  @override
  Future<int> getTodaySteps() => _hub.readTodaySteps();

  Future<int> _cachedSteps() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
  }
}

// ───────────────────────────────── iOS ──────────────────────────────────────
class IosStepTracker implements StepTracker {
  final p2.Pedometer _pedometer = p2.Pedometer();

  @override
  Future<int> getTodaySteps() async {
    if (!await StepCounterPermissions.isActivityGranted()) {
      return await _cachedSteps();
    }

    final prefs = await SharedPreferences.getInstance();
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      final steps = await _pedometer.getStepCount(from: midnight, to: now);
      await StepEngine.applyIosTotal(prefs, steps);
      return steps;
    } catch (e) {
      debugPrint('[IosStepTracker] getTodaySteps error: $e');
      await prefs.reload();
      return prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    }
  }

  @override
  Stream<int> watchTodaySteps() async* {
    yield await getTodaySteps();
    yield* Stream.periodic(const Duration(seconds: 5))
        .asyncMap((_) => getTodaySteps());
  }

  Future<int> _cachedSteps() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
  }
}
