import 'dart:async';
import 'dart:io';

import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/auth/token_storage.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';

class UserService extends GetxService {
  final APIClient _api;

  UserService({APIClient? apiClient})
      : _api = apiClient ?? resolveUserServiceApiClient();

  static APIClient resolveUserServiceApiClient() {
    if (Get.isRegistered<APIClient>()) return Get.find<APIClient>();
    return APIClient(tokenStorage: TokenStorage());
  }

  Future<bool> updateSelectedRoutine({
    required String userId,
    required int routineId,
    int? programDays,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final payload = <String, dynamic>{
        'user_id': userId,
        'routine_id': routineId,
      };
      if (programDays != null) {
        payload['program_days'] = programDays;
      }
      if (startDate != null) {
        payload['start_date'] =
            '${startDate.year.toString().padLeft(4, '0')}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
      }
      if (endDate != null) {
        payload['end_date'] =
            '${endDate.year.toString().padLeft(4, '0')}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';
      }
      final res = await _api
          .post(
            RequestObject(
              uri: URIConstants.usersUpdateSelectedRoutine,
              payload: payload,
            ),
            protected: true,
          )
          .timeout(const Duration(seconds: 10));
      return res['status'] == 'success' || res['success'] == true;
    } on TimeoutException {
      return false;
    } on SocketException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> updateDayList(
    String userId,
    List<int> days, {
    bool preserveSelectedRoutine = false,
  }) async {
    try {
      final sorted = [...days]..sort();
      final api = resolveUserServiceApiClient();
      final res = await api
          .put(
            RequestObject(
              uri: URIConstants.userDayList(userId),
              payload: {
                'days': sorted,
                if (preserveSelectedRoutine)
                  'preserve_selected_routine': true,
              },
            ),
            protected: true,
          )
          .timeout(const Duration(seconds: 12));
      return res['status'] == 'success' || res['statusCode'] == 200;
    } catch (_) {
      return false;
    }
  }
}