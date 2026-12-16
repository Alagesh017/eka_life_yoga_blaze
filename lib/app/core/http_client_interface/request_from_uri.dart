import 'package:get/get.dart';

import '../auth/token_storage.dart';
import '../config/env_config.dart';
import 'api_client.dart';
import 'models/request_object.dart';

/// Resolves the shared [APIClient] from GetX when registered.
APIClient resolveApiClient() {
  if (Get.isRegistered<APIClient>()) return Get.find<APIClient>();
  return APIClient(tokenStorage: TokenStorage());
}

/// Maps an app or external [Uri] to [RequestObject] for [APIClient.get].
RequestObject requestFromUri(Uri uri, {Duration? timeout}) {
  final appBase = Uri.parse(EnvConfig.baseUrl);
  final sameOrigin = uri.scheme == appBase.scheme &&
      uri.host == appBase.host &&
      uri.port == appBase.port;

  if (sameOrigin) {
    final path = uri.path.isEmpty ? '/' : uri.path;
    return RequestObject(
      uri: path,
      queryParameters: uri.queryParameters.isEmpty
          ? const {}
          : Map<String, dynamic>.from(uri.queryParameters),
      timeout: timeout,
    );
  }

  return RequestObject(
    directUrl: true,
    absoluteUrl: uri.toString(),
    timeout: timeout,
  );
}

RequestObject externalRequest(String url, {Duration? timeout}) {
  return RequestObject(
    directUrl: true,
    absoluteUrl: url,
    timeout: timeout,
  );
}

Future<dynamic> apiGetUri(
  Uri uri, {
  bool protected = false,
  Duration? timeout,
}) {
  return resolveApiClient().get(
    requestFromUri(uri, timeout: timeout),
    protected: protected,
  );
}