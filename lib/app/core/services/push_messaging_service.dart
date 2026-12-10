import '../http_client_interface/api_client.dart';

/// No-op until Firebase messaging is wired (Educer parity hook for step/notifications).
class PushMessagingService {
  PushMessagingService._();

  static Future<void> registerCurrentUserToken(
    APIClient api, {
    bool requestSystemPermission = false,
  }) async {}
}