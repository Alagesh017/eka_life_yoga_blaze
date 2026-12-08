import 'dart:io';

import 'package:dio/dio.dart' as dio;

/// True when the failure is due to connectivity/timeouts, not auth or HTTP errors.
bool isNetworkDioException(dio.DioException err) {
  switch (err.type) {
    case dio.DioExceptionType.connectionTimeout:
    case dio.DioExceptionType.sendTimeout:
    case dio.DioExceptionType.receiveTimeout:
    case dio.DioExceptionType.connectionError:
    case dio.DioExceptionType.transformTimeout:
      return true;
    case dio.DioExceptionType.badResponse:
    case dio.DioExceptionType.cancel:
      return false;
    case dio.DioExceptionType.badCertificate:
    case dio.DioExceptionType.unknown:
      break;
  }

  if (err.response != null) return false;

  final underlying = err.error;
  if (underlying is SocketException) return true;
  if (underlying is HandshakeException) return true;
  if (underlying is IOException) return true;

  final message = (err.message ?? '').toLowerCase();
  if (message.contains('network') ||
      message.contains('internet') ||
      message.contains('connection') ||
      message.contains('host lookup') ||
      message.contains('failed host lookup')) {
    return true;
  }

  return err.response == null;
}
