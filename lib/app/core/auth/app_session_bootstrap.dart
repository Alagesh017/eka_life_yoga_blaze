import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../config/env_config.dart';
import '../config/globals.dart';
import 'access_token_utils.dart';
import 'token_refresh_api.dart';
import 'token_refresh_starter.dart';
import 'token_storage.dart';

/// Restores login flags from secure tokens and refreshes JWTs before UI loads.
class AppSessionBootstrap {
  AppSessionBootstrap._();

  static bool _ranColdStart = false;

  /// Call once after [GlobalBindings] so [TokenStorage] is registered.
  static Future<void> restoreOnColdStart() async {
    if (_ranColdStart) return;
    _ranColdStart = true;

    final tokens = _tokens();
    await tokens.migrateFromLegacyIfNeeded();

    final hasTokens = await tokens.hasTokens();
    final prefs = Globals.sharedPreferences;
    final isTrainer = prefs.getBool('isTrainerLoggedIn') ?? false;
    var isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (hasTokens && !isLoggedIn && !isTrainer) {
      await prefs.setBool('isLoggedIn', true);
      isLoggedIn = true;
      debugPrint(
        '[AppSessionBootstrap] Restored isLoggedIn=true from secure tokens',
      );
    }

    if (!isLoggedIn || isTrainer || !hasTokens) return;

    await _refreshTokensIfNeeded(tokens);
    TokenRefreshStarter.startTokenRefreshService();
  }

  /// Re-sync prefs when a logged-in screen (e.g. profile intro) mounts.
  static Future<void> ensurePrefsMatchTokens() async {
    final tokens = _tokens();
    if (!await tokens.hasTokens()) return;

    final prefs = Globals.sharedPreferences;
    final isTrainer = prefs.getBool('isTrainerLoggedIn') ?? false;
    if (isTrainer) return;

    if (!(prefs.getBool('isLoggedIn') ?? false)) {
      await prefs.setBool('isLoggedIn', true);
      debugPrint(
        '[AppSessionBootstrap] ensurePrefsMatchTokens -> isLoggedIn restored',
      );
    }
  }

  static bool hasActiveUserSession() {
    final prefs = Globals.sharedPreferences;
    if (prefs.getBool('isTrainerLoggedIn') ?? false) return true;
    return prefs.getBool('isLoggedIn') ?? false;
  }

  static TokenStorage _tokens() {
    if (Get.isRegistered<TokenStorage>()) {
      return Get.find<TokenStorage>();
    }
    return TokenStorage();
  }

  static Future<void> _refreshTokensIfNeeded(TokenStorage tokens) async {
    try {
      final access = await tokens.readAccess();
      var shouldRefresh = AccessTokenUtils.isExpiredOrExpiringSoon(access);

      final lastSaved = await tokens.readLastSavedAtMillis();
      if (lastSaved != null) {
        final age = DateTime.now().difference(
          DateTime.fromMillisecondsSinceEpoch(lastSaved),
        );
        if (age >= const Duration(minutes: 110)) shouldRefresh = true;
      } else {
        shouldRefresh = true;
      }

      if (!shouldRefresh) return;

      debugPrint(
        '[AppSessionBootstrap] Refreshing tokens during cold start',
      );
      final dio = Dio(
        BaseOptions(
          baseUrl: EnvConfig.baseUrl,
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      await TokenRefreshApi.refreshAndSave(dioClient: dio, tokens: tokens);
    } catch (e) {
      debugPrint('[AppSessionBootstrap] Token refresh on start: $e');
    }
  }
}