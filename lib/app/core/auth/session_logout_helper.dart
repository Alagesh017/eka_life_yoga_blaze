// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import '../../../features/boarding/controller/boarding_controller.dart';
import '../../../features/login/service/social_auth_platform_service.dart';
import '../../../features/login/view/login_page.dart';
import '../../../features/subscription/controller/subscription_controller.dart';
import '../config/globals.dart';
import '../controllers/app_theme_controller.dart';
import '../helpers/controller_cleanup.dart';
import '../http_client_interface/api_client.dart';
import 'token_refresh_service.dart';
import 'token_storage.dart';

/// Clears session and returns the user to login (ported from Educer).
class SessionLogoutHelper {
  static const _secure = FlutterSecureStorage();
  static bool _forcedSessionEndRunning = false;

  static AndroidOptions _android() => const AndroidOptions(
        encryptedSharedPreferences: true,
      );

  static IOSOptions _iOS() => const IOSOptions(
        accessibility: KeychainAccessibility.first_unlock,
      );

  /// After interceptor cleared tokens (refresh failed, concurrent login, etc.).
  static Future<void> handleForcedSessionEnd({String? errorCode}) async {
    if (_forcedSessionEndRunning) return;
    _forcedSessionEndRunning = true;
    try {
      try {
        if (Get.isRegistered<TokenRefreshService>()) {
          Get.find<TokenRefreshService>().stop();
        }
      } catch (_) {}

      await _clearLocalSession();
      _navigateToLogin();
      _scheduleControllerCleanup();

      final overlay = Get.overlayContext ?? Get.key.currentContext;
      if (overlay != null && overlay.mounted) {
        final message = errorCode == 'CONCURRENT_LOGIN'
            ? 'You have been logged out because your account was accessed from another device.'
            : errorCode == 'DEVICE_MISMATCH'
                ? 'Your session has expired due to a device change.'
                : 'Your session has expired. Please log in again.';
        WidgetsBinding.instance.addPostFrameCallback((_) {
          showDialog<void>(
            context: overlay,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              title: const Text('Session Expired'),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        });
      }
    } finally {
      _forcedSessionEndRunning = false;
    }
  }

  static Future<void> signOutFromUserAction({
    BuildContext? context,
    bool revokeOnServer = true,
  }) async {
    try {
      if (Get.isRegistered<TokenRefreshService>()) {
        Get.find<TokenRefreshService>().stop();
      }
    } catch (_) {}

    try {
      if (revokeOnServer && Get.isRegistered<APIClient>()) {
        await Get.find<APIClient>().revokeSessionOnServerBestEffort();
      }
    } catch (_) {
      // Local wipe must always proceed.
    } finally {
      await _clearLocalSession();
      _navigateToLogin();
      _scheduleControllerCleanup();
    }
  }

  static void _scheduleControllerCleanup() {
    Future.delayed(const Duration(milliseconds: 100), () {
      ControllerCleanup.clearAllUserData();
    });
  }

  static Future<void> _clearLocalSession() async {
    final onboardingDone = Globals.sharedPreferences
            .getBool(BoardingController.onboardingCompleteKey) ??
        false;
    final themeMode =
        Globals.sharedPreferences.getString(AppThemeController.storageKey);
    final deviceId = await _tryReadDeviceId();

    try {
      if (Get.isRegistered<TokenStorage>()) {
        await Get.find<TokenStorage>().clear();
      }
    } catch (_) {}

    try {
      await _secure.deleteAll(iOptions: _iOS(), aOptions: _android());
    } catch (_) {}

    try {
      await SubscriptionController.clearSessionSubscriptionAndOrgCache();
      await Globals.sharedPreferences.clear();
      await Globals.sharedPreferences.setBool(
        BoardingController.onboardingCompleteKey,
        onboardingDone,
      );
      if (themeMode != null && themeMode.isNotEmpty) {
        await Globals.sharedPreferences.setString(
          AppThemeController.storageKey,
          themeMode,
        );
      }
      if (deviceId != null && deviceId.isNotEmpty) {
        await Globals.sharedPreferences.setString('device_id', deviceId);
      }
      await Globals.sharedPreferences.setBool('isLoggedIn', false);
      await Globals.sharedPreferences.setBool('isTrainerLoggedIn', false);
      await Globals.sharedPreferences.setBool('first_time_user', false);
    } catch (_) {}

    try {
      if (Get.isRegistered<SocialAuthPlatformService>()) {
        await Get.find<SocialAuthPlatformService>().signOut();
      }
    } catch (_) {}
  }

  static Future<String?> _tryReadDeviceId() async {
    try {
      if (Get.isRegistered<TokenStorage>()) {
        return await Get.find<TokenStorage>().getOrCreateDeviceId();
      }
    } catch (_) {}
    return Globals.sharedPreferences.getString('device_id');
  }

  static void _navigateToLogin() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.offAll(() => const LoginPage());
    });
  }
}