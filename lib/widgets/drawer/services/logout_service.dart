import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/auth/token_storage.dart';
import 'package:get/get.dart';

class LogoutService extends GetxService {
  final APIClient _apiClient;
  final TokenStorage _tokenStorage;

  LogoutService(this._apiClient, this._tokenStorage);

  /// Server revoke (best effort), then always clears local tokens.
  Future<void> signOut() async {
    try {
      await _apiClient.revokeSessionOnServerBestEffort();
    } catch (_) {}
    try {
      await clearTokens();
    } catch (_) {}
  }

  @Deprecated('Use signOut() — local logout always runs after the API call.')
  Future<bool> logout() async {
    await signOut();
    return true;
  }

  /// Clears tokens from secure storage
  Future<void> clearTokens() async {
    try {
      await _tokenStorage.clear();
    } catch (e) {
      rethrow;
    }
  }

  /// Check if user has valid tokens stored
  Future<bool> hasValidTokens() async {
    return await _tokenStorage.hasTokens();
  }
}
