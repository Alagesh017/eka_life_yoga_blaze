import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

import '../../app/core/config/globals.dart';
import 'step_counter_engine.dart';

/// Step-tracking permissions, split per platform.
///  • Android : ACTIVITY_RECOGNITION (foreground service uses a minimal system
///              status notification — we do not request POST_NOTIFICATIONS here).
///  • iOS     : Motion & Fitness (CoreMotion) via Permission.sensors.
class StepCounterPermissions {
  static Future<void> requestAtAppStartup() async {
    final loggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!loggedIn) return;
    await requestActivityIfNeeded();
  }

  static Permission get _stepPermission =>
      Platform.isIOS ? Permission.sensors : Permission.activityRecognition;

  static Future<bool> isActivityGranted() async {
    final s = await _stepPermission.status;
    return s.isGranted || s.isLimited;
  }

  /// Used from the step counter UI (retry button) and before starting tracking.
  static Future<bool> requestActivityIfNeeded() async {
    if (!await isActivityGranted()) {
      final r = await _stepPermission.request();
      if (!(r.isGranted || r.isLimited)) return false;
    }
    return true;
  }

  /// True when the user chose "Don't allow" – show a button calling [openSettings].
  static Future<bool> isPermanentlyDenied() async =>
      (await _stepPermission.status).isPermanentlyDenied;

  static Future<void> openSettings() => openAppSettings();

  /// App settings (Motion & Fitness / Activity recognition / battery).
  static Future<void> openBackgroundTrackingSettings() => openAppSettings();

  /// Android only: opens the battery-optimization screen for this app (user tapped a button).
  static Future<void> openBatteryOptimizationSettings() async {
    if (!Platform.isAndroid) return;
    await Permission.ignoreBatteryOptimizations.request();
    await Globals.sharedPreferences.setBool(StepKeys.batteryOptPrompted, true);
  }

  /// Android only: one system prompt per install unless [force] (settings button).
  static Future<void> requestIgnoreBatteryOptimizations({bool force = false}) async {
    if (!Platform.isAndroid) return;
    if (await Permission.ignoreBatteryOptimizations.isGranted) return;

    final prefs = Globals.sharedPreferences;
    if (!force && (prefs.getBool(StepKeys.batteryOptPrompted) ?? false)) {
      return;
    }

    await Permission.ignoreBatteryOptimizations.request();
    await prefs.setBool(StepKeys.batteryOptPrompted, true);
  }

  /// Android 13+: foreground step service needs a postable notification.
  static Future<bool> canPostStepForegroundNotification() async {
    if (!Platform.isAndroid) return true;
    final n = await Permission.notification.status;
    return n.isGranted || n.isLimited;
  }

  /// System prompts that keep step counting alive when the app is closed.
  /// Call after activity (and ideally notification) permission on the home shell.
  static Future<void> requestBackgroundRuntimeAccess() async {
    if (!Platform.isAndroid) return;
    if (!await isActivityGranted()) return;
    await requestIgnoreBatteryOptimizations();
  }
}
