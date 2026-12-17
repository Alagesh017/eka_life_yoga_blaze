import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/globals.dart';
import '../http_client_interface/api_client.dart';
import '../../../features/step_counter/step_counter_permissions.dart';
import 'permission_request_gate.dart';
import 'push_messaging_service.dart';

/// Notification + physical-activity prompts for logged-in users.
///
/// Requests run once the home shell is visible (not during cold [Bindings] init),
/// sequentially, so Android/iOS do not drop the second system dialog.
class LoggedInAccessPermissions {
  LoggedInAccessPermissions._();

  static const _kDialogGap = Duration(milliseconds: 450);

  static bool _pendingAfterLogin = false;
  static bool _ranThisLaunch = false;
  static bool _inFlight = false;

  /// Call after any successful login/register before navigating away from auth.
  static void markPendingAfterLogin() {
    _pendingAfterLogin = true;
    _ranThisLaunch = false;
  }

  /// After login / profile skip: queue prompts and run once home is ready.
  static void scheduleAfterAuthHomeLanding() {
    markPendingAfterLogin();
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 500), () async {
        await requestWhenHomeVisible(force: true);
      }),
    );
  }

  /// Call when [HomeScreen] (yoga home shell) is shown.
  static Future<void> requestWhenHomeVisible({bool force = false}) async {
    final loggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!loggedIn) return;

    final shouldRun = force || _pendingAfterLogin || !_ranThisLaunch;
    if (!shouldRun || _inFlight) return;

    _inFlight = true;
    _pendingAfterLogin = false;
    _ranThisLaunch = true;

    try {
      await _requestNotifications();
      await Future.delayed(_kDialogGap);
      await _requestPhysicalActivity();
      await Future.delayed(_kDialogGap);
      await _requestBackgroundStepAccess();
      await _registerPushTokenIfPossible();
    } catch (e, st) {
      debugPrint('[LoggedInAccessPermissions] $e\n$st');
    } finally {
      _inFlight = false;
    }
  }

  static Future<void> _requestNotifications() async {
    if (Platform.isIOS) {
      final api = _apiClient();
      if (api == null) return;
      await PushMessagingService.registerCurrentUserToken(
        api,
        requestSystemPermission: true,
      );
      return;
    }

    if (!Platform.isAndroid) return;

    final status = await Permission.notification.status;
    if (status.isGranted || status.isLimited) return;
    if (status.isPermanentlyDenied) return;
    await PermissionRequestGate.run(() => Permission.notification.request());
  }

  static Future<void> _requestPhysicalActivity() async {
    if (Platform.isAndroid) {
      final status = await Permission.activityRecognition.status;
      if (status.isGranted || status.isLimited) return;
      if (status.isPermanentlyDenied) return;
      await PermissionRequestGate.run(
        () => Permission.activityRecognition.request(),
      );
      return;
    }

    if (Platform.isIOS) {
      final motion = await Permission.sensors.status;
      if (motion.isGranted || motion.isLimited) return;
      if (motion.isPermanentlyDenied) return;
      await PermissionRequestGate.run(() => Permission.sensors.request());
      return;
    }

    if (await StepCounterPermissions.isPhysicalMotionGranted()) return;
    if (await StepCounterPermissions.isPermanentlyDenied()) return;
    await StepCounterPermissions.requestActivityIfNeeded();
  }

  /// Health Connect install / step permissions (after notifications + activity).
  static Future<void> _requestBackgroundStepAccess() async {
    if (!await StepCounterPermissions.isPhysicalMotionGranted()) return;
    await StepCounterPermissions.requestHealthConnectIfNeeded();
  }

  static Future<void> _registerPushTokenIfPossible() async {
    if (Platform.isIOS) return;

    final api = _apiClient();
    if (api == null) return;

    if (Platform.isAndroid) {
      final notif = await Permission.notification.status;
      if (!notif.isGranted && !notif.isLimited) return;
    }

    await PushMessagingService.registerCurrentUserToken(
      api,
      requestSystemPermission: false,
    );
  }

  static APIClient? _apiClient() {
    if (!Get.isRegistered<APIClient>()) return null;
    return Get.find<APIClient>();
  }
}