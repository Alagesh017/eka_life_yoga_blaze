import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

import '../../app/core/config/globals.dart';
import '../../app/core/services/permission_request_gate.dart';
import 'repository/health_step_counter_repository.dart';
import 'step_counter_engine.dart';

/// Health Connect / HealthKit + activity recognition permissions.
class StepCounterPermissions {
  static final _repo = StepCounterRepositoryProvider.instance;

  static Future<void> requestAtAppStartup() async {
    final loggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!loggedIn) return;
    await requestActivityIfNeeded();
  }

  static Future<bool> isActivityGranted() => _repo.hasPermissions();

  /// Motion / activity recognition only (not Health Connect read access).
  static Future<bool> hasHealthStepsReadAccess() async {
    return _repo.hasHealthStepsReadAccess();
  }

  /// Health Connect install (if needed) + step read authorization dialog.
  static Future<void> requestHealthConnectIfNeeded() async {
    if (!await isPhysicalMotionGranted()) return;
    if (await hasHealthStepsReadAccess()) return;

    if (Platform.isAndroid && !await _repo.isHealthPlatformInstalled()) {
      await _repo.openHealthPlatformInstall();
    }

    await PermissionRequestGate.run(() => _repo.requestPermissions());
  }

  static Future<bool> isPhysicalMotionGranted() async {
    if (Platform.isAndroid) {
      final activity = await Permission.activityRecognition.status;
      return activity.isGranted || activity.isLimited;
    }
    if (Platform.isIOS) {
      final motion = await Permission.sensors.status;
      return motion.isGranted || motion.isLimited;
    }
    return false;
  }

  /// Shows the system Health Connect / HealthKit dialog when needed.
  static Future<bool> requestActivityIfNeeded() async {
    if (await _repo.hasPermissions()) return true;
    return PermissionRequestGate.run(() => _repo.requestPermissions());
  }

  static Future<bool> isPermanentlyDenied() async {
    if (Platform.isAndroid) {
      final activity = await Permission.activityRecognition.status;
      if (activity.isPermanentlyDenied) return true;
    }
    return false;
  }

  static Future<void> openSettings() => openAppSettings();

  static Future<void> openBackgroundTrackingSettings() async {
    if (Platform.isAndroid && await _repo.isHealthPlatformInstalled()) {
      await _repo.openHealthConnectPermissionSettings();
      return;
    }
    await openAppSettings();
  }

  static Future<void> openNativeBackgroundSetup() async {
    if (Platform.isAndroid && !await _repo.isHealthPlatformInstalled()) {
      await _repo.openHealthPlatformInstall();
      return;
    }
    await openHealthConnectAppPermissions();
  }

  static Future<void> openHealthConnectAppPermissions() async {
    if (!Platform.isAndroid) {
      await openAppSettings();
      return;
    }
    await _repo.openHealthConnectPermissionSettings();
  }

  static Future<void> openBatteryOptimizationSettings() async {
    if (!Platform.isAndroid) return;
    await PermissionRequestGate.run(
      () => Permission.ignoreBatteryOptimizations.request(),
    );
    await Globals.sharedPreferences
        .setBool(StepKeys.batteryOptPrompted, true);
  }

  static Future<void> requestIgnoreBatteryOptimizations({bool force = false}) async {
    if (!Platform.isAndroid) return;
    if (await Permission.ignoreBatteryOptimizations.isGranted) return;

    final prefs = Globals.sharedPreferences;
    if (!force && (prefs.getBool(StepKeys.batteryOptPrompted) ?? false)) {
      return;
    }

    await PermissionRequestGate.run(
      () => Permission.ignoreBatteryOptimizations.request(),
    );
    await prefs.setBool(StepKeys.batteryOptPrompted, true);
  }

  static Future<bool> canPostStepForegroundNotification() async => true;

  static Future<void> requestBackgroundRuntimeAccess() async {}

  static Future<void> requestBackgroundRuntimeOnStepPage({
    bool forceBatteryPrompt = false,
  }) async {
    if (Platform.isAndroid && !await _repo.isHealthPlatformInstalled()) {
      await _repo.openHealthPlatformInstall();
    }
  }

  static Future<bool> canRunBackgroundStepService() async => false;
}