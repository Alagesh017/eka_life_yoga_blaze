import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';

class UserProfileService extends GetxService {
  UserProfileService(this._api);

  final APIClient _api;

  Future<Map<String, dynamic>> getUserByEmail(String userEmail) async {
    final path = '${URIConstants.users}/${Uri.encodeComponent(userEmail)}';
    final res = await _api.get(RequestObject(uri: path), protected: true);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> patchUserProfile({
    required String userId,
    required Map<String, dynamic> changes,
  }) async {
    final path = URIConstants.userById(Uri.encodeComponent(userId));
    final res = await _api.patch(
      RequestObject(
        uri: path,
        headers: const {'Content-Type': 'application/json'},
        payload: changes,
      ),
      protected: true,
    );
    return Map<String, dynamic>.from(res as Map);
  }
}