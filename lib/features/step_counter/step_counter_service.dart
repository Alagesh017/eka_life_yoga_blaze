import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../app/core/auth/session_auth_gate.dart';
import '../../app/core/api_end_points/uri_constants.dart';
import '../../app/core/http_client_interface/api_client.dart';
import '../../app/core/http_client_interface/models/request_object.dart';

class StepCounterService extends GetxService {
  final APIClient _api;

  StepCounterService(this._api);

  /// Upsert today's step data to the backend.
  /// Returns true on success, false on any failure (graceful degradation).
  Future<bool> syncStepData({
    required String userId,
    required String date,
    required String timezone,
    required int steps,
    required int goal,
    required double distanceKm,
    required double calories,
    required int activeMinutes,
    int? trackedSteps,
    List<Map<String, dynamic>>? walkSessions,
  }) async {
    try {
      await SessionAuthGate.ensureFreshAccessToken();
      final req = RequestObject(
        uri: URIConstants.stepData,
        payload: {
          'user_id': userId,
          'date': date,
          'timezone': timezone,
          'steps': steps,
          'goal': goal,
          'distance_km': distanceKm,
          'calories': calories,
          'active_minutes': activeMinutes,
          if (trackedSteps != null) 'tracked_steps': trackedSteps,
          if (walkSessions != null) 'walk_sessions': walkSessions,
        },
      );
      await _api.post(req, protected: true);
      return true;
    } catch (e) {
      debugPrint('[StepCounterService] syncStepData failed: $e');
      return false;
    }
  }

  /// Fetch step history for a user.
  /// Returns a list of daily records, or empty list on failure.
  Future<List<Map<String, dynamic>>> getStepHistory({
    required String userId,
    int limit = 30,
    String? fromDate,
    String? toDate,
  }) async {
    try {
      await SessionAuthGate.ensureFreshAccessToken();
      final params = <String, dynamic>{'limit': limit};
      if (fromDate != null) params['from_date'] = fromDate;
      if (toDate != null) params['to_date'] = toDate;

      final req = RequestObject(
        uri: URIConstants.stepDataByUser(userId),
        queryParameters: params,
      );
      final res = await _api.get(req, protected: true);
      final data = res['data'];
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      debugPrint('[StepCounterService] getStepHistory failed: $e');
      return [];
    }
  }

  /// Fetch step data for a specific date.
  /// Returns null if no record exists or on failure.
  Future<Map<String, dynamic>?> getStepDataByDate({
    required String userId,
    required String date,
  }) async {
    try {
      await SessionAuthGate.ensureFreshAccessToken();
      final req = RequestObject(
        uri: URIConstants.stepDataByDate(userId, date),
      );
      final res = await _api.get(req, protected: true);
      return res['data'] as Map<String, dynamic>?;
    } catch (e) {
      debugPrint('[StepCounterService] getStepDataByDate failed: $e');
      return null;
    }
  }
}
