import 'dart:convert';

import 'package:equatable/equatable.dart';

class RequestObject extends Equatable {
  final String? baseUrl;
  final String? uri;
  final Map<String, String>? headers;
  final dynamic _payload;
  final Duration? timeout;
  /// TCP/connect phase timeout. When omitted, [APIClient] uses its default.
  final Duration? connectTimeout;
  final Map<String, dynamic>? queryParameters;
  final bool directUrl;
  final String? absoluteUrl;

  const RequestObject({
    this.baseUrl = '',
    this.uri = '',
    this.headers,
    this.queryParameters = const {},
    this.timeout,
    this.connectTimeout,
    dynamic payload,
    this.directUrl = false,
    this.absoluteUrl = '', 
  }) : _payload = payload;

  String get payload => _payload != null ? jsonEncode(_payload) : '';

  dynamic get rawPayload => _payload;

  @override
  String toString() {
    String path = '$baseUrl$uri';
    if (directUrl && (absoluteUrl?.isNotEmpty ?? false)) {
      path = absoluteUrl!;
    }
    return path;
  }

  String getPath() {
    String path = '$baseUrl$uri';
    if (directUrl && (absoluteUrl?.isNotEmpty ?? false)) {
      path = absoluteUrl!;
    }
    return path;
  }

  @override
  List<Object?> get props =>
      [baseUrl, headers, queryParameters, timeout, connectTimeout, uri, payload];
}
