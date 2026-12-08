import 'package:dio/dio.dart';

import '../api_end_points/uri_constants.dart';
import '../http_client_interface/network_error_utils.dart';
import '../services/connectivity_service/connectivity_service.dart';
import 'token_storage.dart';

enum TokenRefreshOutcome { success, networkFailure, authFailure }

class TokenRefreshApi {
  static Map<String, dynamic>? _tokenMapFromBody(dynamic data) {
    if (data is! Map) return null;
    final root = Map<String, dynamic>.from(data);
    final inner = root['data'];
    if (inner is Map) {
      return Map<String, dynamic>.from(inner);
    }
    return root;
  }

  static String? errorCodeFromResponse(DioException err) {
    final data = err.response?.data;
    if (data is Map) {
      final code = data['code'];
      if (code != null) return code.toString();
    }
    return null;
  }

  /// Calls `/refresh` and persists new tokens when successful.
  static Future<TokenRefreshOutcome> refreshAndSave({
    required Dio dioClient,
    required TokenStorage tokens,
  }) async {
    try {
      final refresh = await tokens.readRefresh();
      if (refresh == null || refresh.isEmpty) {
        return TokenRefreshOutcome.authFailure;
      }

      final deviceId = await tokens.readDeviceId();

      final res = await dioClient.post(
        URIConstants.refreshToken,
        data: {
          'refresh_token': refresh,
          if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
        },
        options: Options(
          extra: const {'public': true, 'skipAuthRefresh': true},
          headers: const {'Content-Type': 'application/json'},
        ),
      );

      final status = res.statusCode;
      if (status == null || status < 200 || status >= 300) {
        return TokenRefreshOutcome.authFailure;
      }

      final tokenMap = _tokenMapFromBody(res.data);
      if (tokenMap == null) {
        return TokenRefreshOutcome.authFailure;
      }

      final newAccess =
          tokenMap['access_token'] ?? tokenMap['access'];
      final newRefresh =
          tokenMap['refresh_token'] ?? tokenMap['refresh'] ?? refresh;

      if (newAccess is String && newAccess.isNotEmpty) {
        await tokens.save(
          access: newAccess,
          refresh: newRefresh is String ? newRefresh : refresh,
        );
        return TokenRefreshOutcome.success;
      }
      return TokenRefreshOutcome.authFailure;
    } on DioException catch (e) {
      if (isNetworkDioException(e) ||
          await ConnectivityService.isDeviceOffline()) {
        return TokenRefreshOutcome.networkFailure;
      }
      return TokenRefreshOutcome.authFailure;
    } catch (_) {
      return TokenRefreshOutcome.authFailure;
    }
  }
}
