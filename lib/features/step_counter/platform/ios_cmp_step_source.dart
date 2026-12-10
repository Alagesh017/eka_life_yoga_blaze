import 'dart:io';

import 'package:pedometer_2/pedometer_2.dart' as p2;

import '../step_counter_diagnostics.dart';

/// Core Motion CMPedometer — reliable today totals on iOS.
class IosCmpStepSource {
  IosCmpStepSource._();

  static final p2.Pedometer _pedometer = p2.Pedometer();

  static Future<bool> isAvailable() async {
    if (!Platform.isIOS) return false;
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      await _pedometer.getStepCount(from: midnight, to: now);
      return true;
    } catch (e) {
      StepCounterDiagnostics.log('CMPedometer availability: $e');
      return false;
    }
  }

  static Future<int> readTodaySteps() async {
    if (!Platform.isIOS) return 0;
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      return await _pedometer.getStepCount(from: midnight, to: now);
    } catch (e, st) {
      StepCounterDiagnostics.logError('CMPedometer read', e, st);
      return 0;
    }
  }
}