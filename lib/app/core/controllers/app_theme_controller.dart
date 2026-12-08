import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../config/globals.dart';

enum AppThemePreference {
  system,
  light,
  dark;

  String get label {
    switch (this) {
      case AppThemePreference.system:
        return 'System default';
      case AppThemePreference.light:
        return 'Light';
      case AppThemePreference.dark:
        return 'Dark';
    }
  }

  ThemeMode get themeMode {
    switch (this) {
      case AppThemePreference.system:
        return ThemeMode.system;
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
    }
  }

  static AppThemePreference fromStorage(String? value) {
    switch (value) {
      case 'light':
        return AppThemePreference.light;
      case 'dark':
        return AppThemePreference.dark;
      case 'system':
        return AppThemePreference.system;
      default:
        return AppThemePreference.system;
    }
  }

  static AppThemePreference fromThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return AppThemePreference.light;
      case ThemeMode.dark:
        return AppThemePreference.dark;
      case ThemeMode.system:
        return AppThemePreference.system;
    }
  }

  String get storageValue {
    switch (this) {
      case AppThemePreference.system:
        return 'system';
      case AppThemePreference.light:
        return 'light';
      case AppThemePreference.dark:
        return 'dark';
    }
  }
}

class AppThemeController extends GetxController {
  static const String storageKey = 'app_theme_mode';
  static const String _legacyStorageKey = 'theme_mode';

  final Rx<AppThemePreference> preference = AppThemePreference.system.obs;

  ThemeMode get themeMode => preference.value.themeMode;

  @override
  void onInit() {
    super.onInit();
    _loadSaved();
  }

  void _loadSaved() {
    final prefs = Globals.sharedPreferences;
    final raw = prefs.getString(storageKey) ?? prefs.getString(_legacyStorageKey);
    preference.value = AppThemePreference.fromStorage(raw);
    Get.changeThemeMode(themeMode);
  }

  Future<void> setPreference(AppThemePreference value) async {
    preference.value = value;
    Get.changeThemeMode(themeMode);
    await Globals.sharedPreferences.setString(storageKey, value.storageValue);
  }

  /// Onboarding chips (light / dark only).
  Future<void> setTheme(ThemeMode mode) =>
      setPreference(AppThemePreference.fromThemeMode(mode));
}