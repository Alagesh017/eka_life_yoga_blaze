import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../../app/core/config/env_config.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class CalculationService extends GetxService {
  APIClient? _api;

  /// Last human-readable failure from [fetchYogaLogicCode].
  String? lastErrorMessage;

  /// Last API URL used for [fetchYogaLogicCode] (debug).
  String? lastFetchApiUrl;

  /// Azure blob path for pose module when server returns it (debug).
  String? lastBlobSourceUrl;

  CalculationService([this._api]);

  Future<CalculationService> init() async {
    _api ??= Get.find<APIClient>();
    return this;
  }

  static String messageFromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['message'] ?? data['error'] ?? data['detail'];
      if (msg is String && msg.trim().isNotEmpty) return msg.trim();
    }
    if (data is String && data.trim().isNotEmpty) return data.trim();

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Request timed out. The server may be slow or unreachable.';
      case DioExceptionType.connectionError:
        return 'Cannot reach the server. Check your internet connection.';
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        if (code == 502 || code == 503 || code == 504) {
          return 'Server is temporarily unavailable ($code). Please try again.';
        }
        if (code != null) {
          return 'Server error ($code). Please try again later.';
        }
        return 'Server returned an error. Please try again.';
      default:
        return 'Network error. Please try again.';
    }
  }

  /// @nodoc
  /// Internal: Fetches yoga logic code from server (called by controller only)
  @visibleForTesting
  Future<Map<String, String>?> fetchYogaLogicCode({
    required int yogaCodeId,
  }) async {
    lastErrorMessage = null;
    lastFetchApiUrl = null;
    lastBlobSourceUrl = null;
    try {
      final req = RequestObject(
        uri: URIConstants.convertCodeYoga,
        queryParameters: {'yogaCodeId': yogaCodeId},
      );
      final apiUrl = _buildFullApiUrl(req);
      lastFetchApiUrl = apiUrl;
      if (kDebugMode) {
        debugPrint(
          '[YogaCodeFetch] START yogaCodeId=$yogaCodeId apiUrl=$apiUrl',
        );
      }

      final res = await _api!.get(req, protected: true);

      final statusCode = res['statusCode'];
      if (res.isEmpty ||
          (res.length == 1 && statusCode != null && !res.containsKey('dart_code'))) {
        lastErrorMessage =
            'Empty response from server. The yoga service may be down.';
        if (kDebugMode) {
          debugPrint(
            '[YogaCodeFetch] FAIL fetched=false apiUrl=$apiUrl reason=empty_response',
          );
        }
        return null;
      }

      if (res.isNotEmpty) {
        final serverMsg = res['message'] ?? res['error'];
        if (serverMsg is String && serverMsg.trim().isNotEmpty) {
          final dartLogicCode = res['dart_code'] as String?;
          if (dartLogicCode == null || dartLogicCode.isEmpty) {
            lastErrorMessage = serverMsg.trim();
            if (kDebugMode) {
              debugPrint(
                '[YogaCodeFetch] FAIL fetched=false apiUrl=$apiUrl '
                'reason=server_error msg=$lastErrorMessage',
              );
            }
            return null;
          }
        }

        final dartLogicCode = res['dart_code'] as String?;
        final expectedHash = res['hash'] as String?;
        final blobSource = res['blob_source'] as String?;
        final serverApiUrl = res['api_fetch_url'] as String?;
        lastBlobSourceUrl = blobSource;
        if (serverApiUrl != null && serverApiUrl.isNotEmpty) {
          lastFetchApiUrl = serverApiUrl;
        }

        if (dartLogicCode != null && expectedHash != null) {
          final digest = sha256.convert(utf8.encode(dartLogicCode));
          if (digest.toString() == expectedHash) {
            if (kDebugMode) {
              debugPrint(
                '[YogaCodeFetch] OK fetched=true apiUrl=$lastFetchApiUrl '
                'blobSource=$blobSource '
                'codeLen=${dartLogicCode.length}',
              );
            }
            return {
              'dartLogicCode': dartLogicCode,
              'expectedHash': expectedHash,
              if (blobSource != null) 'blobSource': blobSource,
              if (lastFetchApiUrl != null) 'apiFetchUrl': lastFetchApiUrl!,
            };
          }
          lastErrorMessage =
              'Yoga logic failed security check. Please try again.';
          if (kDebugMode) {
            debugPrint(
              '[YogaCodeFetch] FAIL fetched=false apiUrl=$apiUrl reason=hash_mismatch',
            );
          }
          return null;
        }

        if (dartLogicCode == null || dartLogicCode.isEmpty) {
          lastErrorMessage =
              'Server did not return yoga logic for this pose. Try again later.';
          if (kDebugMode) {
            debugPrint(
              '[YogaCodeFetch] FAIL fetched=false apiUrl=$apiUrl '
              'reason=no_dart_code serverError=${res['error']}',
            );
          }
          return null;
        }
      }

      lastErrorMessage ??= 'Unexpected server response. Please try again.';
      if (kDebugMode) {
        debugPrint(
          '[YogaCodeFetch] FAIL fetched=false apiUrl=$apiUrl reason=unexpected_response',
        );
      }
    } on DioException catch (e) {
      lastErrorMessage = messageFromDio(e);
      if (kDebugMode) {
        debugPrint(
          '[YogaCodeFetch] FAIL fetched=false apiUrl=${lastFetchApiUrl ?? "?"} '
          'dio=${e.type} status=${e.response?.statusCode} msg=$lastErrorMessage',
        );
      }
      return null;
    } catch (e) {
      lastErrorMessage = 'Failed to load yoga logic: $e';
      if (kDebugMode) {
        debugPrint(
          '[YogaCodeFetch] FAIL fetched=false apiUrl=${lastFetchApiUrl ?? "?"} error=$e',
        );
      }
      return null;
    }
    return null;
  }

  String _buildFullApiUrl(RequestObject req) {
    final base = EnvConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final path = req.getPath();
    final qp = req.queryParameters;
    if (qp == null || qp.isEmpty) {
      return '$base$path';
    }
    final query = qp.entries
        .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent('${e.value}')}')
        .join('&');
    return '$base$path?$query';
  }

  /// @nodoc
  @visibleForTesting
  Future<Map<String, String>?> getYogaLogicCode({
    required int yogaCodeId,
  }) async {
    return await fetchYogaLogicCode(yogaCodeId: yogaCodeId);
  }
}
