import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../config/env_config.dart';
import '../http_client_interface/api_client.dart';
import 'access_token_utils.dart';
import 'token_refresh_api.dart';
import 'token_storage.dart';
import 'token_refresh_service.dart';

/// Ensures a usable access token before protected API batches (home, progress, org).
class SessionAuthGate {
  SessionAuthGate._();

  static Future<void>? _inFlight;

  static Future<void> ensureFreshAccessToken() async {
    final pending = _inFlight;
    if (pending != null) return pending;

    final future = _ensureFreshAccessTokenImpl();
    _inFlight = future;
    try {
      await future;
    } finally {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    }
  }

  static Future<void> _ensureFreshAccessTokenImpl() async {
    TokenStorage tokens;
    if (Get.isRegistered<TokenStorage>()) {
      tokens = Get.find<TokenStorage>();
    } else {
      tokens = TokenStorage();
    }

    final access = await tokens.readAccess();
    if (!AccessTokenUtils.isExpiredOrExpiringSoon(access)) return;

    debugPrint('[SessionAuthGate] Access token expired or expiring — refreshing');

    if (Get.isRegistered<TokenRefreshService>() &&
        Get.isRegistered<APIClient>()) {
      final refreshService = Get.find<TokenRefreshService>();
      await refreshService.refreshIfNeededNow();
      return;
    }

    if (!Get.isRegistered<APIClient>()) {
      final dio = Dio(BaseOptions(baseUrl: EnvConfig.baseUrl));
      await TokenRefreshApi.refreshAndSave(dioClient: dio, tokens: tokens);
      return;
    }

    final dio = Get.find<APIClient>().dioClient;
    await TokenRefreshApi.refreshAndSave(dioClient: dio, tokens: tokens);
  }
}
