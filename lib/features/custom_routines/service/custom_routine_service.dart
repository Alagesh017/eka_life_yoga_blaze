import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../controller/yoga_category_controller.dart';

class CustomRoutineService extends GetxService {
  final APIClient _api;

  CustomRoutineService(this._api);

  Future<List<YogaCategory>> fetchCategories({bool protected = false}) async {
    try {
      const req = RequestObject(uri: URIConstants.category);
      final res = await _api.get(req, protected: protected);

      if (res['data'] is List) {
        final categories = <YogaCategory>[];
        for (final item in res['data']) {
          if (item is Map<String, dynamic>) {
            categories.add(YogaCategory.fromJson(item));
          }
        }
        return categories;
      }
      return [];
    } catch (e) {
      throw Exception('Error fetching categories: $e');
    }
  }

  Future<List<YogaPose>> fetchPosesByCategory(
    int categoryId, {
    bool protected = false,
  }) async {
    try {
      final req =
          RequestObject(uri: '${URIConstants.fetchingYoga}/$categoryId');
      final res = await _api.get(req, protected: protected);

      if (res['data'] is List) {
        final poses = <YogaPose>[];
        for (final item in res['data']) {
          if (item is Map<String, dynamic>) {
            poses.add(YogaPose.fromJson(item));
          }
        }
        return poses;
      }
      return [];
    } catch (e) {
      throw Exception('Error fetching poses: $e');
    }
  }

  Future<Map<String, dynamic>> createRoutine({
    required String routineName,
    required String description,
    required String startDate,
    required String endDate,
    required List<int> selectedDayIds,
    required int? routineType,
    required String? routineDifficulty,
    required List<Map<String, dynamic>> days,
    bool protected = true,
  }) async {
    try {
      final payload = {
        'routine_name': routineName,
        'description': description,
        'start_date': startDate,
        'end_date': endDate,
        'selected_day_ids': selectedDayIds,
        'routine_type': routineType,
        'routine_difficulty': routineDifficulty,
        'days': days,
      };

      final req = RequestObject(
        uri: URIConstants.yogaRoutines,
        payload: payload,
      );

      final res = await _api.post(req, protected: protected);
      return res;
    } catch (e) {
      throw Exception('Error creating routine: $e');
    }
  }

  Future<Map<String, dynamic>> updateRoutine({
    required int routineId,
    required String routineName,
    required String description,
    required String startDate,
    required String endDate,
    required List<int> selectedDayIds,
    required int? routineType,
    required String? routineDifficulty,
    required List<Map<String, dynamic>> days,
    bool protected = true,
  }) async {
    try {
      final payload = {
        'routine_id': routineId,
        'routine_name': routineName,
        'description': description,
        'start_date': startDate,
        'end_date': endDate,
        'selected_day_ids': selectedDayIds,
        'routine_type': routineType,
        'routine_difficulty': routineDifficulty,
        'days': days,
      };

      final req = RequestObject(
        uri: URIConstants.yogaRoutines,
        payload: payload,
      );

      final res = await _api.put(req, protected: protected);
      return res;
    } catch (e) {
      throw Exception('Error updating routine: $e');
    }
  }

  Future<bool> validateRoutineName(String name) async {
    // Add any async validation logic here
    // For now, just basic validation
    return name.trim().isNotEmpty;
  }

  Future<bool> validateDescription(String description) async {
    // Add any async validation logic here
    return description.trim().isNotEmpty;
  }
}
