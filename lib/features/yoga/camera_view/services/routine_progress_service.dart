// lib/features/yoga/camera_view/services/routine_progress_service.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../../app/core/http_client_interface/models/request_object.dart';

class RoutineProgressService extends GetxService {
  APIClient? _api;

  RoutineProgressService([this._api]);

  Future<RoutineProgressService> init() async {
    _api ??= Get.find<APIClient>();
    return this;
  }

  /// Mark a yoga pose as completed in a routine
  Future<Map<String, dynamic>> markYogaCompleted(
    Map<String, dynamic> payload, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/mark',
      payload: payload,
    );
    try {
      final res = await _api!.post(req, protected: protected);

      return res;
    } catch (e, stackTrace) {
      debugPrint('API Error in markYogaCompleted: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Remove completion mark for a yoga pose
  Future<Map<String, dynamic>> removeYogaCompletion(
    String userId,
    int routineId,
    int yogaId, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/$userId/$routineId/$yogaId',
    );
    try {
      final res = await _api!.delete(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Get routine progress for a user.
  /// Optional [date] (YYYY-MM-DD) filters completions to that local day.
  Future<Map<String, dynamic>> getRoutineProgress(
    String userId,
    int routineId, {
    String? date,
    String? tz,
    bool protected = true,
  }) async {
    final queryParameters = <String, dynamic>{};
    if (date != null && date.isNotEmpty) queryParameters['date'] = date;
    if (tz != null && tz.isNotEmpty) queryParameters['tz'] = tz;

    final req = RequestObject(
      uri: '/routine_progress/${Uri.encodeComponent(userId)}/$routineId',
      queryParameters: queryParameters,
    );
    try {
      final res = await _api!.get(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Get routine progress organized by day
  Future<Map<String, dynamic>> getRoutineProgressByDay(
    String userId,
    int routineId, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/$userId/$routineId/by_day',
    );
    try {
      final res = await _api!.get(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Get all routine progress for a user
  Future<Map<String, dynamic>> getAllRoutineProgress(
    String userId, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/$userId/all',
    );
    try {
      final res = await _api!.get(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Get per-set records for a routine filtered by date (YYYY-MM-DD)
  Future<Map<String, dynamic>> getRoutineRecords(
    String userId,
    int routineId, {
    String? date, // YYYY-MM-DD, optional — server defaults to today
    String? tz, // UTC offset e.g. '+05:30'
    bool protected = true,
  }) async {
    final queryParameters = <String, dynamic>{};
    if (date != null && date.isNotEmpty) queryParameters['date'] = date;
    if (tz != null && tz.isNotEmpty) queryParameters['tz'] = tz;

    final req = RequestObject(
      uri:
          '/routine_progress/${Uri.encodeComponent(userId)}/$routineId/records',
      queryParameters: queryParameters,
    );
    try {
      final res = await _api!.get(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Reset all progress for a routine
  Future<Map<String, dynamic>> resetRoutineProgress(
    String userId,
    int routineId, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/$userId/$routineId/reset',
    );
    try {
      final res = await _api!.delete(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  // ========== NEW CYCLE & SWITCHING METHODS ==========

  /// Get current cycle status for a routine
  Future<Map<String, dynamic>> getCurrentCycle(
    String userId,
    int routineId, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/$userId/$routineId/current_cycle',
    );
    try {
      final res = await _api!.get(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Start a new cycle for a routine
  Future<Map<String, dynamic>> startNewCycle(
    String userId,
    int routineId, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/$userId/$routineId/start_new_cycle',
    );
    try {
      final res = await _api!.post(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Check if switching routines and get previous routine info
  Future<Map<String, dynamic>> checkRoutineSwitch(
    String userId,
    int newRoutineId, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/$userId/check_switch/$newRoutineId',
    );
    try {
      final res = await _api!.get(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Set a routine as the active one
  Future<Map<String, dynamic>> setActiveRoutine(
    String userId,
    int routineId, {
    bool protected = true,
  }) async {
    final req = RequestObject(
      uri: '/routine_progress/$userId/set_active/$routineId',
    );
    try {
      final res = await _api!.post(req, protected: protected);
      return res;
    } catch (e) {
      rethrow;
    }
  }

  /// Get all incomplete routines for displaying on home screen
  Future<List<Map<String, dynamic>>> getIncompleteRoutines(
    String userId, {
    bool protected = true,
  }) async {
    try {
      final data = await getAllRoutineProgress(userId, protected: protected);
      final routines = List<Map<String, dynamic>>.from(data['routines'] ?? []);

      // Filter incomplete routines (0% < progress < 100%)
      return routines.where((r) {
        final percentage = r['completion_percentage'] ?? 0;
        return percentage > 0 && percentage < 100;
      }).toList();
    } catch (e) {
      rethrow;
    }
  }
}
