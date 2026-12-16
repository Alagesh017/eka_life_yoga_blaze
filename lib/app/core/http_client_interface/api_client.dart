import 'package:dio/dio.dart' as dio;
import 'package:flutter/foundation.dart';

import '../api_end_points/uri_constants.dart';
import '../auth/token_storage.dart';
import '../config/env_config.dart';
import 'interceptors/auth_interceptor.dart';
import 'models/request_object.dart';

export 'interceptors/auth_interceptor.dart' show ForcedLogoutCallback;

class APIClient {
  late final dio.Dio _dio;
  final TokenStorage _tokenStorage;

  dio.Dio get dioClient => _dio;

  static const Duration _defaultConnectTimeout = Duration(seconds: 15);
  static const Duration _defaultReceiveTimeout =
      kReleaseMode ? Duration(seconds: 30) : Duration(seconds: 30);

  static const Duration catalogConnectTimeout = Duration(seconds: 25);
  static const Duration catalogReceiveTimeout = Duration(seconds: 45);

  static const Duration _defaultTimeout = _defaultReceiveTimeout;

  APIClient({
    dio.Dio? dioClient,
    required TokenStorage tokenStorage,
    List<dio.Interceptor>? extraInterceptors,
    ForcedLogoutCallback? onForcedLogout,
  }) : _tokenStorage = tokenStorage {
    _dio = dioClient ??
        dio.Dio(
          dio.BaseOptions(
            baseUrl: EnvConfig.baseUrl,
            receiveTimeout: _defaultReceiveTimeout,
            connectTimeout: _defaultConnectTimeout,
            headers: const {'Accept-Charset': 'utf-8'},
            validateStatus: (status) =>
                status != null && status >= 200 && status < 300,
          ),
        );

    _dio.interceptors.clear();
    _dio.interceptors.add(_ConnectTimeoutInterceptor());
    _dio.interceptors.add(
      AuthInterceptor(_dio, _tokenStorage, onForcedLogout),
    );
    if (extraInterceptors != null && extraInterceptors.isNotEmpty) {
      _dio.interceptors.addAll(extraInterceptors);
    }
  }

  dio.Options _optionsFor(
    RequestObject requestObject, {
    required bool protected,
    Map<String, dynamic>? headers,
    dio.ResponseType? responseType,
    bool? followRedirects,
    bool Function(int? status)? validateStatus,
  }) {
    return dio.Options(
      headers: headers ?? requestObject.headers ?? {},
      extra: {
        'auth': protected,
        if (requestObject.connectTimeout != null)
          'connectTimeout': requestObject.connectTimeout,
      },
      sendTimeout: requestObject.timeout ?? _defaultTimeout,
      receiveTimeout: requestObject.timeout ?? _defaultTimeout,
      responseType: responseType,
      followRedirects: followRedirects,
      validateStatus: validateStatus,
    );
  }

  Future<Map<String, dynamic>> get(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    return _dio
        .get<dynamic>(
          requestObject.getPath(),
          queryParameters: requestObject.queryParameters ?? {},
          options: _optionsFor(requestObject, protected: protected),
        )
        .then(processResponse);
  }

  Future<dio.Response<List<int>>> getBytes(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    return _dio.get<List<int>>(
      requestObject.getPath(),
      options: _optionsFor(
        requestObject,
        protected: protected,
        responseType: dio.ResponseType.bytes,
        followRedirects: false,
        validateStatus: (status) => status == 200,
      ),
    );
  }

  Future<Map<String, dynamic>> post(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      ...?requestObject.headers,
    };
    return _dio
        .post<dynamic>(
          requestObject.getPath(),
          data: requestObject.rawPayload,
          options: _optionsFor(
            requestObject,
            protected: protected,
            headers: headers,
          ),
        )
        .then(processResponse);
  }

  Future<Map<String, dynamic>> put(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    return _dio
        .put<dynamic>(
          requestObject.getPath(),
          data: requestObject.rawPayload ?? requestObject.payload,
          options: _optionsFor(requestObject, protected: protected),
        )
        .then(processResponse);
  }

  Future<Map<String, dynamic>> patch(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    return _dio
        .patch<dynamic>(
          requestObject.getPath(),
          data: requestObject.rawPayload ?? requestObject.payload,
          options: _optionsFor(requestObject, protected: protected),
        )
        .then(processResponse);
  }

  Future<Map<String, dynamic>> delete(
    RequestObject requestObject, {
    bool protected = false,
  }) async {
    return _dio
        .delete<dynamic>(
          requestObject.getPath(),
          queryParameters: requestObject.queryParameters,
          options: _optionsFor(requestObject, protected: protected),
        )
        .then(processResponse);
  }

  Future<void> revokeSessionOnServerBestEffort() async {
    try {
      await _dio
          .post<dynamic>(
            URIConstants.logout,
            data: const <String, dynamic>{},
            options: dio.Options(
              headers: const {'Content-Type': 'application/json'},
              extra: const {
                'public': true,
                'skipAuthRefresh': true,
              },
              sendTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 6),
              validateStatus: (_) => true,
            ),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  Map<String, dynamic> processResponse(dio.Response<dynamic> response) {
    if (response.data == '' || response.data == null) {
      return <String, dynamic>{'statusCode': response.statusCode};
    }
    if (response.data is List) {
      return <String, dynamic>{'data': response.data};
    }
    if (response.data is String) {
      return <String, dynamic>{'data': response.data};
    }
  if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    return <String, dynamic>{'data': response.data};
  }
}

class _ConnectTimeoutInterceptor extends dio.Interceptor {
  @override
  void onRequest(
    dio.RequestOptions options,
    dio.RequestInterceptorHandler handler,
  ) {
    final override = options.extra['connectTimeout'];
    if (override is Duration) {
      options.connectTimeout = override;
    }
    handler.next(options);
  }
}