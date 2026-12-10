import 'dart:io';

import 'package:flutter/services.dart';

import '../step_counter_diagnostics.dart';

/// Native Health Connect permission helpers (Android 14+ runtime check, settings deep link).
class AndroidHealthPermissionsChannel {
  AndroidHealthPermissionsChannel._();

  static const _channel = MethodChannel('com.dce.educer/health_permissions');

  static Future<bool?> hasReadStepsPermission() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<bool>('hasHealthStepsPermission');
    } catch (e) {
      StepCounterDiagnostics.log('hasHealthStepsPermission: $e');
      return null;
    }
  }

  static Future<bool> openHealthConnectPermissionSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      final ok =
          await _channel.invokeMethod<bool>('openHealthConnectPermissionSettings');
      return ok == true;
    } catch (e) {
      StepCounterDiagnostics.log('openHealthConnectPermissionSettings: $e');
      return false;
    }
  }
}