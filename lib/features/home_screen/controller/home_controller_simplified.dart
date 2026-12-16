import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/http_client_interface/request_from_uri.dart';

class HomeControllerSimplified extends GetxController {
  final routines = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  DateTime? _lastFetchTime;
  static const _cacheDuration = Duration(minutes: 5);

  @override
  void onInit() {
    super.onInit();
    fetchRoutines();
  }

  Future<void> fetchRoutines({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheDuration &&
        routines.isNotEmpty) {
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    try {
      final userId = Globals.sharedPreferences.getString('user_id') ??
          Globals.sharedPreferences.getString('uid');

      if (userId == null || userId.isEmpty) {
        errorMessage.value = 'User ID not found';
        isLoading.value = false;
        return;
      }

      final body = await resolveApiClient()
          .get(
            RequestObject(
              uri: URIConstants.builtinRoutines,
              queryParameters: {'user_id': userId},
              timeout: const Duration(seconds: 10),
            ),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('Request timeout'),
          );

      final dynamic rawList =
          body['data'] ?? body['yoga_routines'] ?? body['routines'];
      final List<dynamic>? routineList = rawList is List ? rawList : null;

      if (routineList != null) {
        routines.value = routineList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _lastFetchTime = DateTime.now();
      } else {
        errorMessage.value = 'Invalid response format';
      }
    } catch (e) {
      errorMessage.value = 'Error: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  Map<String, int?> getRoutineProgress(int routineId) {
    return {'completed': null, 'total': null};
  }

  void clearCache() {
    _lastFetchTime = null;
  }
}