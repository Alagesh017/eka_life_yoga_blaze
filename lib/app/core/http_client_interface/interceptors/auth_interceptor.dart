import 'dart:async';

import 'package:dio/dio.dart' as dio;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Response;

import '../../api_end_points/uri_constants.dart';
import '../../auth/session_logout_helper.dart';
import '../../auth/token_refresh_api.dart';
import '../../auth/token_refresh_service.dart';
import '../../auth/token_storage.dart';
import '../../config/globals.dart';
import '../../services/connectivity_service/connectivity_service.dart';
import '../network_error_utils.dart';

typedef ForcedLogoutCallback = Future<void> Function({String? errorCode});

class AuthInterceptor extends dio.QueuedInterceptor {
  AuthInterceptor(this.dioClient, this.tokens, [this.onForcedLogout]);

  final dio.Dio dioClient;
  final TokenStorage tokens;
  final ForcedLogoutCallback? onForcedLogout;

  static final Set<String> _publicPaths = {
    URIConstants.login,
    URIConstants.trainerLogin,
    URIConstants.googleLogin,
    URIConstants.googleRegister,
    URIConstants.appleLogin,
    URIConstants.appleRegister,
    URIConstants.register,
    URIConstants.registerDetails,
    URIConstants.days,
    URIConstants.routineFetch,
    URIConstants.generateOtp,
    URIConstants.verifyOtp,
    URIConstants.resendOtp,
    URIConstants.forgotPassword,
    URIConstants.updatePassword,
    URIConstants.refreshToken,
    URIConstants.logout,
  };

  bool _isPublic(dio.RequestOptions o) {
    final extra = o.extra;

    if (extra['public'] == true) return true;
    if (extra['forceAuth'] == true) return false;
    if (extra['auth'] == false) return true;

    final path = Uri.tryParse(o.uri.toString())?.path ?? o.path;
    return _publicPaths.any((p) => path == p || path.endsWith(p));
  }

  bool _isOnUnauthScreen() {
    try {
      final loggedIn =
          Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
      return !loggedIn;
    } catch (_) {
      return false;
    }
  }

  bool _isTokenExpirationError(dynamic data) {
    if (data is! Map) return true;

    final message = data['message']?.toString().toLowerCase() ?? '';
    final error = data['error']?.toString().toLowerCase() ?? '';

    const authFailurePatterns = [
      'invalid password',
      'user not verified',
      'please register',
      'invalid google token',
      'uid mismatch',
      'email mismatch',
      'missing user',
    ];

    for (final pattern in authFailurePatterns) {
      if (message.contains(pattern) || error.contains(pattern)) {
        return false;
      }
    }

    return true;
  }

  Completer<TokenRefreshOutcome>? _refreshCompleter;

  @override
  void onRequest(
    dio.RequestOptions options,
    dio.RequestInterceptorHandler handler,
  ) async {
    if (_isPublic(options)) {
      return handler.next(options);
    }
    final access = await tokens.readAccess();
    if (access == null || access.isEmpty) {
      return handler.reject(
        dio.DioException(
          requestOptions: options,
          type: dio.DioExceptionType.cancel,
          error: 'No access token; protected request skipped',
          message: 'No access token; protected request skipped',
        ),
      );
    }
    options.headers['Authorization'] = 'Bearer $access';
    handler.next(options);
  }

  @override
  void onError(
    dio.DioException err,
    dio.ErrorInterceptorHandler handler,
  ) async {
    final path = err.requestOptions.path;
    final isRefreshCall = path.endsWith(URIConstants.refreshToken);
    final network = isNetworkDioException(err);

    if (!(isRefreshCall && network)) {
      try {
        debugPrint(
          'AuthInterceptor.onError -> path=$path status=${err.response?.statusCode} '
          'type=${err.type}',
        );
      } catch (_) {}
    }

    if (err.type == dio.DioExceptionType.cancel) {
      return handler.next(err);
    }

    if (isNetworkDioException(err)) {
      ConnectivityService.displayConnectivityError();
      return handler.next(err);
    }

    if (isRefreshCall) {
      if (await _shouldTreatAsOffline(err)) {
        return handler.next(err);
      }
      if (!_isOnUnauthScreen()) {
        final code = TokenRefreshApi.errorCodeFromResponse(err);
        await _forceLogout(errorCode: code);
      }
      return handler.next(err);
    }

    if (_isPublic(err.requestOptions)) {
      return handler.next(err);
    }

    final is401 = err.response?.statusCode == 401;
    if (is401) {
      final data = err.response?.data;
      final code = data is Map ? data['code']?.toString() : null;

      if (code == 'CONCURRENT_LOGIN' || code == 'DEVICE_MISMATCH') {
        if (!_isOnUnauthScreen()) {
          await _forceLogout(errorCode: code);
        }
        return handler.next(err);
      }

      final isTokenError = _isTokenExpirationError(data);
      if (!isTokenError) {
        return handler.next(err);
      }

      if (err.requestOptions.extra['skipAuthRefresh'] == true) {
        return handler.next(err);
      }
    }

    final hasRetried = err.requestOptions.extra['retried'] == true;
    if (!is401 || hasRetried) {
      return handler.next(err);
    }

    try {
      final outcome = await _coordinateTokenRefresh();
      switch (outcome) {
        case TokenRefreshOutcome.success:
          final retried = await _retry(err.requestOptions);
          return handler.resolve(retried);
        case TokenRefreshOutcome.networkFailure:
          debugPrint(
            'AuthInterceptor -> refresh offline; keeping session',
          );
          ConnectivityService.displayConnectivityError();
          return handler.next(err);
        case TokenRefreshOutcome.authFailure:
          if (!_isOnUnauthScreen()) {
            await _forceLogout();
          }
          return handler.next(err);
      }
    } catch (e) {
      debugPrint('AuthInterceptor.onError -> refresh flow error: $e');
      if (e is dio.DioException && isNetworkDioException(e)) {
        ConnectivityService.displayConnectivityError();
      }
      return handler.next(err);
    }
  }

  Future<void> _forceLogout({String? errorCode}) async {
    final onboarding =
        Globals.sharedPreferences.getBool('first_time_user') ?? false;
    if (onboarding) {
      debugPrint(
        'AuthInterceptor: keeping session during profile onboarding',
      );
      return;
    }

    if (onForcedLogout != null) {
      await onForcedLogout!(errorCode: errorCode);
      return;
    }
    await SessionLogoutHelper.handleForcedSessionEnd(errorCode: errorCode);
  }

  Future<TokenRefreshOutcome> _coordinateTokenRefresh() async {
    final inFlight = _refreshCompleter;
    if (inFlight != null) {
      return inFlight.future;
    }

    final completer = Completer<TokenRefreshOutcome>();
    _refreshCompleter = completer;
    try {
      final outcome = await TokenRefreshApi.refreshAndSave(
        dioClient: dioClient,
        tokens: tokens,
      );
      if (outcome == TokenRefreshOutcome.success) {
        try {
          if (Get.isRegistered<TokenRefreshService>()) {
            Get.find<TokenRefreshService>().reset();
          }
        } catch (_) {}
      }
      completer.complete(outcome);
      return outcome;
    } catch (e) {
      const outcome = TokenRefreshOutcome.networkFailure;
      completer.complete(outcome);
      return outcome;
    } finally {
      if (identical(_refreshCompleter, completer)) {
        _refreshCompleter = null;
      }
    }
  }

  Future<bool> _shouldTreatAsOffline(dio.DioException err) async {
    if (isNetworkDioException(err)) return true;
    return ConnectivityService.isDeviceOffline();
  }

  Future<dio.Response<dynamic>> _retry(dio.RequestOptions req) async {
    final access = await tokens.readAccess();
    final opts = dio.Options(
      method: req.method,
      headers: {
        ...req.headers,
        if (access != null && access.isNotEmpty)
          'Authorization': 'Bearer $access',
      },
      responseType: req.responseType,
      contentType: req.contentType,
      followRedirects: req.followRedirects,
      receiveTimeout: req.receiveTimeout,
      sendTimeout: req.sendTimeout,
      extra: {
        ...req.extra,
        'retried': true,
      },
    );

    final url = req.uri.toString();
    return dioClient.request(
      url,
      data: req.data,
      queryParameters: req.queryParameters,
      options: opts,
    );
  }
}