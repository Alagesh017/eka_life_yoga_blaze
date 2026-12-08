import 'package:dio/dio.dart';

import '../api_end_points/uri_constants.dart';
import '../auth/token_storage.dart';
import '../config/env_config.dart';
import 'models/request_object.dart';

class APIClient {
  static const Duration catalogConnectTimeout = Duration(seconds: 25);
  static const Duration catalogReceiveTimeout = Duration(seconds: 45);

  APIClient({TokenStorage? tokenStorage, Dio? dioClient})
      : _tokens = tokenStorage ?? TokenStorage(),
        _dio = dioClient ??
            Dio(
              BaseOptions(
                baseUrl: EnvConfig.baseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
                headers: const {'Accept-Charset': 'utf-8'},
                validateStatus: (status) =>
                    status != null && status >= 200 && status < 300,
              ),
            );

  final TokenStorage _tokens;
  final Dio _dio;

  Dio get dioClient => _dio;

  Future<Map<String, dynamic>> post(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    Object? data = requestObject.rawPayload;
    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      ...?requestObject.headers,
    };

    if (protected) {
      final access = await _tokens.readAccess();
      if (access != null && access.isNotEmpty) {
        headers['Authorization'] = 'Bearer $access';
      }
    }

    final response = await _dio.post<dynamic>(
      requestObject.getPath(),
      data: data,
      options: Options(headers: headers),
    );

    final body = response.data;
    if (body is Map<String, dynamic>) return body;
    if (body is Map) return Map<String, dynamic>.from(body);
    return {'status': 'error', 'error': 'Unexpected response'};
  }

  Map<String, dynamic> _mapResponse(dynamic body, {int? statusCode}) {
    if (body is Map<String, dynamic>) return body;
    if (body is Map) return Map<String, dynamic>.from(body);
  if (body == null || body == '') {
      return <String, dynamic>{if (statusCode != null) 'statusCode': statusCode};
    }
    return {'data': body, if (statusCode != null) 'statusCode': statusCode};
  }

  Future<Map<String, dynamic>> put(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      ...?requestObject.headers,
    };

    if (protected) {
      final access = await _tokens.readAccess();
      if (access != null && access.isNotEmpty) {
        headers['Authorization'] = 'Bearer $access';
      }
    }

    final response = await _dio.put<dynamic>(
      requestObject.getPath(),
      data: requestObject.rawPayload,
      options: Options(headers: headers),
    );
    return _mapResponse(response.data, statusCode: response.statusCode);
  }

  Future<Map<String, dynamic>> patch(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      ...?requestObject.headers,
    };

    if (protected) {
      final access = await _tokens.readAccess();
      if (access != null && access.isNotEmpty) {
        headers['Authorization'] = 'Bearer $access';
      }
    }

    final response = await _dio.patch<dynamic>(
      requestObject.getPath(),
      data: requestObject.rawPayload,
      options: Options(headers: headers),
    );
    return _mapResponse(response.data, statusCode: response.statusCode);
  }

  Future<dynamic> get(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    final headers = <String, dynamic>{
      'Accept': 'application/json',
      ...?requestObject.headers,
    };

    if (protected) {
      final access = await _tokens.readAccess();
      if (access != null && access.isNotEmpty) {
        headers['Authorization'] = 'Bearer $access';
      }
    }

    final response = await _dio.get<dynamic>(
      requestObject.getPath(),
      queryParameters: requestObject.queryParameters,
      options: Options(
        headers: headers,
        sendTimeout: requestObject.timeout,
        receiveTimeout: requestObject.timeout,
      ),
    );
    return response.data;
  }

  Future<Map<String, dynamic>> delete(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    final headers = <String, dynamic>{
      'Accept': 'application/json',
      ...?requestObject.headers,
    };

    if (protected) {
      final access = await _tokens.readAccess();
      if (access != null && access.isNotEmpty) {
        headers['Authorization'] = 'Bearer $access';
      }
    }

    final response = await _dio.delete<dynamic>(
      requestObject.getPath(),
      queryParameters: requestObject.queryParameters,
      options: Options(headers: headers),
    );

    return _mapResponse(response.data, statusCode: response.statusCode);
  }

  Future<void> revokeSessionOnServerBestEffort() async {
    final access = await _tokens.readAccess();
    final headers = <String, dynamic>{'Content-Type': 'application/json'};
    if (access != null && access.isNotEmpty) {
      headers['Authorization'] = 'Bearer $access';
    }
    try {
      await _dio
          .post<dynamic>(
            URIConstants.logout,
            data: const <String, dynamic>{},
            options: Options(
              headers: headers,
              sendTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 6),
              validateStatus: (_) => true,
            ),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }
}