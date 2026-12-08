import 'package:get/get.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../widgets/yoga_models.dart';

/// Service for handling all yoga category and routine-related API calls
class YogaCategoryService extends GetxService {
  final APIClient _apiClient = Get.find<APIClient>();

  /// Fetches all categories with their yoga poses in a single API call
  /// Returns a map with categories list and a cache of yoga poses by category ID
  Future<({List<YogaCategory> categories, Map<int, List<YogaPose>> cache})>
      fetchCategoriesWithYogas() async {
    const request = RequestObject(
      uri: URIConstants.yogaCategoryMainAllWithYogas,
      connectTimeout: APIClient.catalogConnectTimeout,
      timeout: APIClient.catalogReceiveTimeout,
    );

    final response = await _apiClient.get(request, protected: true);
    final decoded = response;

    if (decoded['status'] == 'success' && decoded['data'] is List) {
      final categories = <YogaCategory>[];
      final cache = <int, List<YogaPose>>{};

      for (final categoryData in decoded['data']) {
        final category = YogaCategory.fromJson(categoryData);

        // Store yoga poses for this category in cache
        if (categoryData['yogas'] is List) {
          final yogas = (categoryData['yogas'] as List)
              .map((yogaJson) => YogaPose.fromJson(yogaJson))
              .toList();
          cache[category.id] = yogas;
        }

        categories.add(category);
      }

      return (categories: categories, cache: cache);
    }

    throw Exception('Failed to parse categories');
  }

  /// Updates user's day list (practice days) on the server
  /// Returns true if successful, false otherwise
  Future<bool> updateUserDayList({
    required String userId,
    required List<int> days,
  }) async {
    try {
      if (userId.isEmpty) return false;

      final request = RequestObject(
        uri: URIConstants.userDayList(userId),
        payload: {'days': days},
        timeout: const Duration(seconds: 10),
      );

      await _apiClient.put(request, protected: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Sets the selected routine for a user on the server
  Future<void> setSelectedRoutine({
    required String userId,
    required int routineId,
  }) async {
    try {
      final request = RequestObject(
        uri: URIConstants.usersUpdateSelectedRoutine,
        payload: {'user_id': userId, 'routine_id': routineId},
        timeout: const Duration(seconds: 10),
      );

      await _apiClient.post(request, protected: true);
    } catch (_) {
      // Silently fail - non-critical operation
    }
  }

  /// Creates a new yoga routine
  /// Returns the saved routine JSON response from server
  Future<Map<String, dynamic>> createRoutine({
    required String routineName,
    required String description,
    required int? routineType,
    required String? difficultyLevel,
    required List<int> daysList,
    required Map<String, List<Map<String, dynamic>>> yogaMetadata,
    required String startDate,
    required String endDate,
    required String createdBy,
  }) async {
    final payload = {
      "routine_yoga_name": routineName,
      "description": description,
      "routine_type": routineType,
      "difficulty_level": difficultyLevel,
      "activity_type": "custom",
      "day_preference": "selected",
      "days_list": daysList,
      "yoga_metadata": yogaMetadata,
      "start_Date": startDate,
      "end_date": endDate,
      "status": "active",
      "created_by": createdBy,
    };

    final request = RequestObject(
      uri: URIConstants.yogaRoutines,
      payload: payload,
      timeout: const Duration(seconds: 10),
    );

    final response = await _apiClient.post(request, protected: true);
    return response;
  }

  /// Updates an existing yoga routine
  /// Returns the updated routine JSON response from server
  Future<Map<String, dynamic>> updateRoutine({
    required int routineId,
    required String routineName,
    required String description,
    required int? routineType,
    required String? difficultyLevel,
    required List<int> daysList,
    required Map<String, List<Map<String, dynamic>>> yogaMetadata,
    required String startDate,
    required String endDate,
    required String createdBy,
  }) async {
    final payload = {
      "routine_yoga_name": routineName,
      "description": description,
      "routine_type": routineType,
      "difficulty_level": difficultyLevel,
      "activity_type": "custom",
      "day_preference": "selected",
      "days_list": daysList,
      "yoga_metadata": yogaMetadata,
      "start_Date": startDate,
      "end_date": endDate,
      "status": "active",
      "created_by": createdBy,
    };

    final request = RequestObject(
      uri: '${URIConstants.yogaRoutines}/$routineId',
      payload: payload,
      timeout: const Duration(seconds: 10),
    );

    final response = await _apiClient.put(request, protected: true);
    return response;
  }
}
