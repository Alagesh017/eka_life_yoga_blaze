import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'token_refresh_service.dart';

/// Starts proactive token refresh after login or session restore.
class TokenRefreshStarter {
  static void startTokenRefreshService() {
    try {
      if (!Get.isRegistered<TokenRefreshService>()) return;
      final refreshService = Get.find<TokenRefreshService>();
      refreshService.start();
      debugPrint('TokenRefreshStarter -> Token refresh service started');
    } catch (e) {
      debugPrint(
        'TokenRefreshStarter -> Error starting token refresh service: $e',
      );
    }
  }
}