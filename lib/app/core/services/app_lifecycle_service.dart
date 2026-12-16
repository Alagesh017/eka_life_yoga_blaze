import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../auth/token_refresh_service.dart';
import '../config/globals.dart';
import '../../../features/step_counter/step_counter_lifecycle.dart';
import '../auth/token_refresh_starter.dart';

/// App lifecycle observer (step counter resume sync — Educer parity).
class AppLifecycleService extends GetxService with WidgetsBindingObserver {
  TokenRefreshService? _tokenRefreshService;

  Future<AppLifecycleService> init() async {
    WidgetsBinding.instance.addObserver(this);
    await _initializeTokenRefresh();
    return this;
  }

  Future<void> _initializeTokenRefresh() async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!Get.isRegistered<TokenRefreshService>()) return;
      final loggedIn =
          Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
      if (!loggedIn) return;
      _tokenRefreshService = Get.find<TokenRefreshService>();
      _tokenRefreshService?.start();
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _tokenRefreshService?.start();
        TokenRefreshStarter.startTokenRefreshService();
        unawaited(StepCounterLifecycle.onAppResumed());
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _tokenRefreshService?.stop();
        break;
      default:
        break;
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}