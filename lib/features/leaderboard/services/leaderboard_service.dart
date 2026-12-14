import 'dart:convert';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import 'package:get/get.dart';

class LeaderboardFetchResult {
  const LeaderboardFetchResult({
    required this.rows,
    required this.scope,
  });

  final List<Map<String, dynamic>> rows;
  final String scope;
}

class LeaderboardService extends GetxService {
  final APIClient _api;
  LeaderboardService(this._api);

  static const _kCacheKey = 'leaderboard_daily_cache_v2';

  Future<LeaderboardFetchResult> fetchDailyLeaderboard({
    required String scope,
    String? tz,
    String? date,
  }) async {
    final qp = <String, String>{'scope': scope};
    if (tz != null && tz.isNotEmpty) qp['tz'] = tz;
    if (date != null && date.isNotEmpty) qp['date'] = date;

    try {
      final res = await _api.get(
        RequestObject(
          uri: URIConstants.yogaLeaderboard,
          queryParameters: qp,
        ),
        protected: true,
      );

      final list = res['leaderboard'];
      final resolvedScope = res['scope']?.toString() ?? scope;
      if (list is! List) {
        return LeaderboardFetchResult(rows: const [], scope: resolvedScope);
      }

      var parsed = list
          .whereType<Map>()
          .map((raw) => Map<String, dynamic>.from(raw))
          .map(_mapLeaderboardRow)
          .toList();
      // Server already applies org/public scope — do not re-filter by local org_id.
      parsed = _rerank(parsed);

      await _persistOrgIdFromResponse(Map<String, dynamic>.from(res as Map));
      await _writeCache(date ?? '', resolvedScope, parsed);
      return LeaderboardFetchResult(rows: parsed, scope: resolvedScope);
    } on Object catch (_) {
      final legacy = await _fetchLegacyAllUsers(
        tz: tz,
        date: date,
        scope: scope,
      );
      if (legacy.isNotEmpty) {
        await _writeCache(date ?? '', scope, legacy);
        return LeaderboardFetchResult(rows: legacy, scope: scope);
      }
      final cached = readCachedLeaderboard(date ?? '', scope);
      if (cached != null) {
        return LeaderboardFetchResult(rows: cached, scope: scope);
      }
      return LeaderboardFetchResult(rows: const [], scope: scope);
    }
  }

  Future<List<Map<String, dynamic>>> _fetchLegacyAllUsers({
    String? tz,
    String? date,
    required String scope,
  }) async {
    final qp = <String, String>{};
    if (tz != null && tz.isNotEmpty) qp['tz'] = tz;
    final dayKey = date ?? '';
    try {
      final res = await _api.get(
        RequestObject(uri: URIConstants.yogadata, queryParameters: qp),
        protected: true,
      );
      final users = _parseLegacyUsers(res);
      return _legacyRankForDay(users, dayKey, scope: scope);
    } catch (_) {
      return const [];
    }
  }

  List<Map<String, dynamic>> _parseLegacyUsers(dynamic res) {
    final users = <Map<String, dynamic>>[];
    void addUser(dynamic raw) {
      if (raw is Map && (raw.containsKey('yoga_metadata'))) {
        users.add(Map<String, dynamic>.from(raw));
      }
    }
    if (res is List) {
      for (final item in res) {
        addUser(item);
      }
    } else if (res is Map && res['data'] is List) {
      for (final item in res['data'] as List) {
        addUser(item);
      }
    }
    return users;
  }

  List<Map<String, dynamic>> _legacyRankForDay(
    List<Map<String, dynamic>> users,
    String dayKey, {
    required String scope,
  }) {
    if (dayKey.isEmpty) return const [];
    final entries = <Map<String, dynamic>>[];
    for (final user in users) {
      final meta = user['yoga_metadata'];
      if (meta is! Map) continue;
      final sessions = meta[dayKey];
      if (sessions is! List || sessions.isEmpty) continue;
      Map<String, dynamic>? best;
      for (final s in sessions) {
        if (s is! Map) continue;
        final m = Map<String, dynamic>.from(s);
        if (best == null ||
            ((m['calories'] as num?) ?? 0) >=
                ((best['calories'] as num?) ?? 0)) {
          best = m;
        }
      }
      if (best == null) continue;
      final orgRaw = user['org_id'];
      int? orgId;
      if (orgRaw is int) {
        orgId = orgRaw;
      } else if (orgRaw != null) {
        orgId = int.tryParse(orgRaw.toString());
      }
      entries.add({
        'userId': (user['user_id'] ?? '').toString(),
        'userName': (user['user_name'] ?? user['username'] ?? user['user_id'])
            .toString(),
        'orgId': orgId,
        'calories': ((best['calories'] as num?) ?? 0).toDouble(),
        'accuracy': ((best['accuracy'] as num?) ?? 0).toDouble(),
        'rank': 0,
      });
    }
    final scoped = _applyScopeFilter(entries, scope);
    entries
      ..clear()
      ..addAll(scoped);
    entries.sort(
      (a, b) =>
          (b['calories'] as double).compareTo(a['calories'] as double),
    );
    for (var i = 0; i < entries.length; i++) {
      if (i > 0 &&
          entries[i]['calories'] == entries[i - 1]['calories']) {
        entries[i]['rank'] = entries[i - 1]['rank'];
      } else {
        entries[i]['rank'] = i + 1;
      }
    }
    return entries;
  }

  List<Map<String, dynamic>>? readCachedLeaderboard(
    String dateKey,
    String scope,
  ) {
    try {
      final raw = Globals.sharedPreferences.getString(_kCacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      if (decoded['date']?.toString() != dateKey) return null;
      if (decoded['scope']?.toString() != scope) return null;
      final list = decoded['rows'];
      if (list is! List) return null;
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(
    String dateKey,
    String scope,
    List<Map<String, dynamic>> rows,
  ) async {
    if (dateKey.isEmpty) return;
    try {
      await Globals.sharedPreferences.setString(
        _kCacheKey,
        jsonEncode({'date': dateKey, 'scope': scope, 'rows': rows}),
      );
    } catch (_) {}
  }

  Map<String, dynamic> _mapLeaderboardRow(Map<String, dynamic> e) {
    final orgRaw = e['org_id'];
    int? orgId;
    if (orgRaw is int) {
      orgId = orgRaw;
    } else if (orgRaw != null) {
      orgId = int.tryParse(orgRaw.toString());
    }
    return {
      'userId': (e['user_id'] ?? e['userId'])?.toString() ?? '',
      'userName':
          (e['user_name'] ?? e['userName'] ?? e['username'] ?? '').toString(),
      'orgId': orgId,
      'calories': ((e['calories'] as num?) ?? 0).toDouble(),
      'accuracy': ((e['accuracy'] as num?) ?? 0).toDouble(),
      'holdTime': ((e['hold_time'] as num?) ?? 0).toInt(),
      'rank': (e['rank'] as num?)?.toInt() ?? 0,
      'profileImageUrl': e['profile_image_url'],
    };
  }

  List<Map<String, dynamic>> _applyScopeFilter(
    List<Map<String, dynamic>> rows,
    String scope,
  ) {
    final myOrg = Globals.sharedPreferences.getInt('org_id');
    if (scope == 'org' && myOrg != null && myOrg > 0) {
      return rows.where((r) => r['orgId'] == myOrg).toList();
    }
    if (scope == 'public') {
      return rows.where((r) => r['orgId'] == null).toList();
    }
    return rows;
  }

  Future<void> _persistOrgIdFromResponse(Map<String, dynamic> res) async {
    if (res['scope']?.toString() != 'org') return;
    final raw = res['org_id'];
    if (raw == null) return;
    final parsed = raw is int ? raw : int.tryParse(raw.toString());
    if (parsed != null && parsed > 0) {
      await Globals.sharedPreferences.setInt('org_id', parsed);
    }
  }

  List<Map<String, dynamic>> _rerank(List<Map<String, dynamic>> rows) {
    final sorted = List<Map<String, dynamic>>.from(rows);
    sorted.sort(
      (a, b) =>
          (b['calories'] as double).compareTo(a['calories'] as double),
    );
    for (var i = 0; i < sorted.length; i++) {
      final row = Map<String, dynamic>.from(sorted[i]);
      if (i > 0 &&
          row['calories'] == sorted[i - 1]['calories']) {
        row['rank'] = sorted[i - 1]['rank'];
      } else {
        row['rank'] = i + 1;
      }
      sorted[i] = row;
    }
    return sorted;
  }
}
