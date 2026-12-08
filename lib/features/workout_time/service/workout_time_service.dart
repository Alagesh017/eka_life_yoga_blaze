import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import 'package:get/get.dart';

import '../../../app/common/utils/text_encoding_utils.dart';

class WorkoutTimeService extends GetxService {
  final APIClient _api;

  WorkoutTimeService({required APIClient apiClient}) : _api = apiClient;

  /// Updates preferred_workout_time for an existing (already onboarded) user.
  /// Called from the profile settings page.
  Future<Map<String, dynamic>> updateWorkoutTime({
    required String userId,
    required String preferredWorkoutTime,
  }) async {
    final req = RequestObject(
      uri: URIConstants.updateWorkoutTime,
      headers: const {'Content-Type': 'application/json'},
      payload: {
        'user_id': userId,
        'preferred_workout_time': preferredWorkoutTime,
      },
    );
    return await _api.post(req, protected: true);
  }

  Future<List<String>> getBatchQuotes({int limit = 360}) async {
    final req = RequestObject(
      uri: '${URIConstants.getRandomQuotes}?limit=$limit',
    );

    try {
      final res = await _api.get(req, protected: true);
      if (res['status'] == 'success' && res['quotes'] != null) {
        return repairDisplayTextList(
          List<String>.from(res['quotes']).toSet().toList(),
        );
      }
    } catch (e) {
      // Return fallback quotes on network error
    }
    return [
      "The only bad workout is the one that didn't happen.",
      "Strive for progress, not perfection.",
      "Make time for yourself.",
      "Clear your mind of can't.",
      "Doubt kills more dreams than failure ever will.",
      "Focus on your breathing, and let everything else fall away.",
      "Be stronger than your excuses.",
    ];
  }
}
