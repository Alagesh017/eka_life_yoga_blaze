import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';

class AskAiRoutineSuggestionService extends GetxService {
  AskAiRoutineSuggestionService({APIClient? api})
      : _api = api ?? Get.find<APIClient>();

  final APIClient _api;

  Future<Map<String, dynamic>?> fetchSuggestions({int limit = 8}) async {
    final res = await _api.get(
      RequestObject(
        uri: '${URIConstants.aiRoutineSuggestions}?limit=$limit',
        headers: const {'Accept': 'application/json'},
      ),
      protected: true,
    );
    final map = Map<String, dynamic>.from(res as Map);
    if (map['status'] != 'success') return null;
    return map;
  }

  Future<Map<String, dynamic>?> applyRoutine({
    required int routineId,
    bool updatePreferredDays = true,
    List<int>? dayList,
  }) async {
    final payload = <String, dynamic>{
      'routine_id': routineId,
      'update_preferred_days': updatePreferredDays,
    };
    if (dayList != null && dayList.isNotEmpty) {
      payload['day_list'] = dayList;
    }
    final res = await _api.post(
      RequestObject(
        uri: URIConstants.aiRoutineSuggestionsApply,
        payload: payload,
      ),
      protected: true,
    );
    return Map<String, dynamic>.from(res as Map);
  }
}