import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import 'package:get/get.dart';

class StepsLeaderboardFetchResult {
  const StepsLeaderboardFetchResult({
    required this.rows,
    required this.scope,
  });

  final List<Map<String, dynamic>> rows;
  final String scope;
}

class StepsLeaderboardService extends GetxService {
  StepsLeaderboardService(this._api);

  final APIClient _api;

  Future<StepsLeaderboardFetchResult> fetchDailyLeaderboard({
    required String scope,
    String? tz,
    String? date,
  }) async {
    final qp = <String, String>{'scope': scope};
    if (tz != null && tz.isNotEmpty) qp['tz'] = tz;
    if (date != null && date.isNotEmpty) qp['date'] = date;

    final res = await _api.get(
      RequestObject(
        uri: URIConstants.homeStepsLeaderboard,
        queryParameters: qp,
      ),
      protected: true,
    );

    final list = res['leaderboard'];
    final resolvedScope = res['scope']?.toString() ?? scope;
    if (list is! List) {
      return StepsLeaderboardFetchResult(rows: const [], scope: resolvedScope);
    }

    final parsed = list
        .whereType<Map>()
        .map((raw) => _mapRow(Map<String, dynamic>.from(raw)))
        .toList();
    return StepsLeaderboardFetchResult(
      rows: _rerank(parsed),
      scope: resolvedScope,
    );
  }

  Map<String, dynamic> _mapRow(Map<String, dynamic> e) {
    return {
      'userId': (e['user_id'] ?? e['userId'])?.toString() ?? '',
      'userName':
          (e['user_name'] ?? e['userName'] ?? e['username'] ?? '').toString(),
      'steps': ((e['steps'] as num?) ?? 0).toInt(),
      'rank': (e['rank'] as num?)?.toInt() ?? 0,
    };
  }

  List<Map<String, dynamic>> _rerank(List<Map<String, dynamic>> rows) {
    final sorted = List<Map<String, dynamic>>.from(rows);
    sorted.sort((a, b) => (b['steps'] as int).compareTo(a['steps'] as int));
    for (var i = 0; i < sorted.length; i++) {
      final row = Map<String, dynamic>.from(sorted[i]);
      if (i > 0 && row['steps'] == sorted[i - 1]['steps']) {
        row['rank'] = sorted[i - 1]['rank'];
      } else {
        row['rank'] = i + 1;
      }
      sorted[i] = row;
    }
    return sorted;
  }
}