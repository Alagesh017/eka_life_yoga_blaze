import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../config/globals.dart';
import 'session_logout_helper.dart';
import 'token_refresh_api.dart';
import 'token_storage.dart';
import 'access_token_utils.dart';

class TokenRefreshService extends GetxService {
  final Dio dioClient;
  final TokenStorage tokens;

  Timer? _refreshTimer;
  bool _isRefreshing = false;

  static const Duration tokenLifetime = Duration(minutes: 120);
  static const Duration refreshTrigger = Duration(minutes: 110);
  static const Duration expiryMargin = Duration(seconds: 30);

  TokenRefreshService(this.dioClient, this.tokens);

  void start() {
    stop();
    debugPrint('TokenRefreshService.start() -> Starting proactive refresh');
    _scheduleNextRefresh();
  }

  void stop() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    debugPrint('TokenRefreshService.stop() -> Stopped proactive refresh');
  }

  Future<void> _scheduleNextRefresh() async {
    try {
      final access = await tokens.readAccess();
      final jwtExp = AccessTokenUtils.expiryUtc(access);
      if (jwtExp != null) {
        final timeUntilJwtExpiry =
            jwtExp.toLocal().difference(DateTime.now()) - expiryMargin;
        if (timeUntilJwtExpiry <= Duration.zero) {
          await _performRefresh();
          _refreshTimer = Timer(const Duration(seconds: 30), _scheduleNextRefresh);
          return;
        }
        if (timeUntilJwtExpiry < refreshTrigger) {
          _refreshTimer = Timer(timeUntilJwtExpiry, _performRefresh);
          return;
        }
      }

      final lastSaved = await tokens.readLastSavedAtMillis();

      if (lastSaved == null) {
        _refreshTimer =
            Timer(const Duration(seconds: 30), _scheduleNextRefresh);
        return;
      }

      final lastSavedTime = DateTime.fromMillisecondsSinceEpoch(lastSaved);
      final now = DateTime.now();
      final timeSinceLastSave = now.difference(lastSavedTime);

      final timeUntilExpiry = tokenLifetime - timeSinceLastSave;
      final isExpiredOrExpiring = timeUntilExpiry <= expiryMargin;

      if (isExpiredOrExpiring || timeSinceLastSave >= refreshTrigger) {
        await _performRefresh();
        _refreshTimer = Timer(refreshTrigger, _performRefresh);
      } else {
        final timeUntilRefresh = refreshTrigger - timeSinceLastSave;
        _refreshTimer = Timer(timeUntilRefresh, _scheduleNextRefresh);
      }
    } catch (e) {
      debugPrint('TokenRefreshService._scheduleNextRefresh() -> Error: $e');
      _refreshTimer = Timer(const Duration(seconds: 30), _scheduleNextRefresh);
    }
  }

  Future<void> _performRefresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;

    try {
      final loggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
      if (!loggedIn) return;

      debugPrint(
          'TokenRefreshService._performRefresh() -> Refreshing tokens proactively');

      final outcome = await TokenRefreshApi.refreshAndSave(
        dioClient: dioClient,
        tokens: tokens,
      );

      switch (outcome) {
        case TokenRefreshOutcome.success:
          debugPrint(
              'TokenRefreshService._performRefresh() -> Tokens refreshed successfully');
          break;
        case TokenRefreshOutcome.networkFailure:
          debugPrint(
              'TokenRefreshService._performRefresh() -> Offline, will retry later');
          break;
        case TokenRefreshOutcome.authFailure:
          final onboarding =
              Globals.sharedPreferences.getBool('first_time_user') ?? false;
          if (onboarding) {
            debugPrint(
              'TokenRefreshService._performRefresh() -> Refresh failed during '
              'profile onboarding; keeping local session',
            );
            break;
          }
          debugPrint(
              'TokenRefreshService._performRefresh() -> Refresh rejected, ending session');
          await SessionLogoutHelper.handleForcedSessionEnd();
          break;
      }
    } catch (e) {
      debugPrint('TokenRefreshService._performRefresh() -> Error: $e');
    } finally {
      _isRefreshing = false;
    }
  }

  Future<bool> refreshNow() async {
    await _performRefresh();
    _scheduleNextRefresh();
    return !_isRefreshing;
  }

  /// Proactive refresh when JWT [exp] is near/past (startup / before protected calls).
  Future<bool> refreshIfNeededNow() async {
    final access = await tokens.readAccess();
    if (!AccessTokenUtils.isExpiredOrExpiringSoon(access)) {
      return true;
    }
    await _performRefresh();
    _scheduleNextRefresh();
    final updated = await tokens.readAccess();
    return updated != null &&
        updated.isNotEmpty &&
        !AccessTokenUtils.isExpiredOrExpiringSoon(updated);
  }

  void reset() {
    debugPrint('TokenRefreshService.reset() -> Resetting refresh timer');
    _scheduleNextRefresh();
  }

  void dispose() {
    stop();
  }
}
