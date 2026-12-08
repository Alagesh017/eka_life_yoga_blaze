import 'package:get/get.dart';
import '../../../app/common/widgets_lib/app_widgets.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';

class UserService extends GetxService {
  static APIClient get _apiClient => Get.find<APIClient>();

  static Future<Map<String, dynamic>?> getUserDetails(String userId) async {
    try {
      const requestObject = RequestObject(
        uri: URIConstants.users,
      );

      final response = await _apiClient.get(
        requestObject,
        protected: true, // Protected route - requires authentication
      );

      if (response['status'] == 'success') {
        List<dynamic> users = response['users'] ?? [];
        final user = users.firstWhere(
          (user) => user['user_id'] == userId,
          orElse: () => null,
        );
        return user;
      }
    } catch (e) {
      debugPrint("Error fetching user details: $e");
    }
    return null;
  }

  static Future<bool> deactivateUser(String userId) async {
    try {
      final requestObject = RequestObject(
        uri: URIConstants.deleteUser(userId),
      );

      final response = await _apiClient.delete(
        requestObject,
        protected: true, // Protected route - requires authentication
      );

      // Check for success status or 200 status code
      return response['status'] == 'success' || response['statusCode'] == 200;
    } catch (e) {
      debugPrint("Error deactivating user: $e");
      return false;
    }
  }
}
