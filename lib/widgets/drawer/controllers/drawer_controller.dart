// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/common/widgets_lib/flash_snack_bar/flash_snack_bar_show.dart';
import '../../../app/core/auth/session_logout_helper.dart';
import '../../../app/core/config/globals.dart';
import '../../../features/step_counter/step_counter_page.dart';
import '../../../features/step_counter/step_background_service.dart';
import '../../../styles/themes/app_colors.dart';
import '../services/user_service.dart';
class DrawerControllerX extends GetxController with WidgetsBindingObserver {
  var isNotificationsEnabled = false.obs;
  var isStepBgTrackingEnabled = false.obs;
  var username = 'Guest'.obs;
  var gender = ''.obs;
  var userId = ''.obs;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _loadUserData();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkNotificationPermissionStatus();
      _refreshFirebaseToken();
      reloadUserData();
      _reloadStepBgTracking();
    }
  }

  /// Call from [Scaffold.onEndDrawerChanged] so avatar/gender match SharedPreferences
  /// after profile edits or login (drawer controller may have stale `.obs` values).
  static void onEndDrawerChanged(bool isOpened) {
    if (!isOpened) return;
    if (!Get.isRegistered<DrawerControllerX>()) return;
    final ctrl = Get.find<DrawerControllerX>();
    ctrl.reloadUserData();
    ctrl._reloadStepBgTracking();
  }

  Future<void> _checkNotificationPermissionStatus() async {
    final status = await Permission.notification.status;
    isNotificationsEnabled.value = status.isGranted;
    await Globals.sharedPreferences
        .setBool('isNotificationEnabled', status.isGranted);
  }

  Future<void> _refreshFirebaseToken() async {
    // Firebase removed - no token refresh needed
  }

  Future<void> _loadUserData() async {
    userId.value = Globals.sharedPreferences.getString('user_id') ?? '';
    username.value = Globals.sharedPreferences.getString('username') ?? 'Guest';
    gender.value = Globals.sharedPreferences.getString('gender') ?? '';
    isNotificationsEnabled.value =
        Globals.sharedPreferences.getBool('isNotificationEnabled') ?? false;
    isStepBgTrackingEnabled.value =
        Globals.sharedPreferences.getBool('sc_bg_enabled') ?? false;
    update();
  }

  Future<void> reloadUserData() async {
    await _loadUserData();
    update();
  }

  Future<void> _reloadStepBgTracking() async {
    isStepBgTrackingEnabled.value =
        Globals.sharedPreferences.getBool('sc_bg_enabled') ?? false;
  }

  Future<void> updateGender(String newGender) async {
    gender.value = newGender;
    await Globals.sharedPreferences.setString('gender', newGender);
    update();
  }

  /// Same rules and paths as [UserProfileScreen.getProfileImage].
  String getProfileImage() {
    final g = gender.value.toLowerCase().trim();
    if (g == 'male' || g == 'm' || g == '1') {
      return 'assets/male_profile.jpg';
    }
    if (g == 'female' || g == 'f' || g == '2' || g == '0') {
      return 'assets/female_profile.jpg';
    }
    return 'assets/images/girl.png';
  }

  Future<void> toggleNotifications(bool value) async {
    const notificationKey = 'isNotificationEnabled';

    try {
      if (value) {
        final status = await Permission.notification.request();

        if (status.isGranted) {
          isNotificationsEnabled.value = true;
          await Globals.sharedPreferences.setBool(notificationKey, true);
        } else {
          bool openSettings = await _showEnableNotificationDialog();
          if (openSettings) {
            Future.delayed(const Duration(milliseconds: 300), () async {
              await openAppSettings();
            });
          }
        }
      } else {
        isNotificationsEnabled.value = false;
        await Globals.sharedPreferences.setBool(notificationKey, false);

        bool openSettings = await _showDisableNotificationDialog();
        if (openSettings) {
          Future.delayed(const Duration(milliseconds: 300), () async {
            await openAppSettings();
          });
        }
      }
    } catch (e) {
      // Silent error handling
    }
  }

  Future<bool> _showEnableNotificationDialog() async {
    return await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Enable Notifications'),
            content: const Text(
                'Do you want to enable notifications in the app settings?'),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text('Go to Settings'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<bool> _showDisableNotificationDialog() async {
    return await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Disable Notifications'),
            content: const Text(
                'Notifications are turned off. Do you want to go to settings to disable them completely?'),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text('Go to Settings'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> toggleStepBackgroundTracking(bool value) async {
    try {
      if (value) {
        final activity = await Permission.activityRecognition.request();
        if (!activity.isGranted) {
          _showStepPermissionDialog('Activity Permission Required',
              'Activity recognition permission is required to track your steps in the background.');
          isStepBgTrackingEnabled.value = false;
          await Globals.sharedPreferences.setBool('sc_bg_enabled', false);
          return;
        }
        await StepBackgroundService.start();
        StepBackgroundService.notifySettingsChanged();
        isStepBgTrackingEnabled.value = true;
        await Globals.sharedPreferences.setBool('sc_bg_enabled', true);
      } else {
        await StepBackgroundService.stop();
        isStepBgTrackingEnabled.value = false;
        await Globals.sharedPreferences.setBool('sc_bg_enabled', false);
      }
      if (Get.isRegistered<StepCounterPageController>()) {
        final sc = Get.find<StepCounterPageController>();
        sc.bgEnabled.value = value;
        sc.bgRunning.value = await StepBackgroundService.isRunning();
      }
    } catch (e) {
      debugPrint('toggleStepBackgroundTracking error: $e');
    }
  }

  void _showStepPermissionDialog(String title, String message) {
    Get.dialog(
      AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              openAppSettings();
            },
            child: const Text('Go to Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> logout(BuildContext context) async {
    final bool shouldLogout = await _showLogoutDialog(context);
    if (!shouldLogout) return;

    try {
      await SessionLogoutHelper.signOutFromUserAction(context: context);
    } catch (_) {
      await SessionLogoutHelper.signOutFromUserAction(
        context: context,
        revokeOnServer: false,
      );
    }
  }

  Future<bool> _showLogoutDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, animValue, child) {
                return Transform.scale(
                  scale: 0.8 + (0.2 * animValue),
                  child: Opacity(
                    opacity: animValue,
                    child: child,
                  ),
                );
              },
              child: AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                backgroundColor: AppColors.white,
                title: Column(
                  children: [
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.elasticOut,
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, scaleValue, child) {
                        return Transform.scale(
                          scale: scaleValue,
                          child: child,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primaryColor, AppColors.teal600],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          color: AppColors.white,
                          size: 48,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Log Out',
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.grey600,
                      ),
                    ),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Are you sure you want to log out?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        color: AppColors.grey600,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.teal100.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primaryColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.primaryColor,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'You can sign back in anytime.',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                actions: [
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: AppColors.grey100,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.grey600,
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: AppColors.primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Yes, Log Out',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.white,
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ) ??
        false;
  }

  Future<void> deactivateAccount(BuildContext context) async {
    bool confirmDeactivation = await _showConfirmationDialog(context);
    if (!confirmDeactivation) return;

    String userIdToDeactivate = userId.value.trim();
    if (userIdToDeactivate.isEmpty) {
      userIdToDeactivate =
          Globals.sharedPreferences.getString('user_id')?.trim() ?? '';
    }
    if (userIdToDeactivate.isEmpty) {
      Get.snackbar(
        'Error',
        'Could not determine your account. Please log out and try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.red,
        colorText: AppColors.white,
      );
      return;
    }

    final success = await UserService.deactivateUser(userIdToDeactivate);
    if (success) {
      if (context.mounted) {
        FlashSnackbar.show(
          context,
          message: 'Your account has been successfully deleted.',
          messageType: MessageType.success,
        );
      }

      await SessionLogoutHelper.signOutFromUserAction(
        context: context,
        revokeOnServer: false,
      );
    } else {
      Get.snackbar(
        "Error",
        "Failed to deactivate account. Please try again later.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.red,
        colorText: AppColors.white,
      );
    }
  }

  Future<bool> _showConfirmationDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, animValue, child) {
                return Transform.scale(
                  scale: 0.8 + (0.2 * animValue),
                  child: Opacity(
                    opacity: animValue,
                    child: child,
                  ),
                );
              },
              child: AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                backgroundColor: AppColors.white,
                title: Column(
                  children: [
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.elasticOut,
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, scaleValue, child) {
                        return Transform.scale(
                          scale: scaleValue,
                          child: child,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.red.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.warning_rounded,
                          color: AppColors.red,
                          size: 48,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Delete Account',
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.grey600,
                      ),
                    ),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Are you sure you want to delete your account?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        color: AppColors.grey600,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.red.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.red.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'This action cannot be undone.',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppColors.red,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                actions: [
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: AppColors.grey100,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.grey600,
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: AppColors.red,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Yes, Delete',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.white,
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ) ??
        false;
  }
}
