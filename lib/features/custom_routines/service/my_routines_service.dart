import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';

class MyRoutinesService extends GetxService {
  final APIClient _api;

  MyRoutinesService(this._api);

  /// Shared with [RoutinesService] — same endpoint and query.
  static String _cacheKey(String userId) =>
      'yoga_routines_created_by_${userId.trim()}';

  Future<void> _writeCache(
      String userId, List<Map<String, dynamic>> list) async {
    if (list.isEmpty) return;
    try {
      await Globals.sharedPreferences.setString(
        _cacheKey(userId),
        jsonEncode(list),
      );
    } catch (e) {
      debugPrint('MyRoutinesService._writeCache: $e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchRoutines({
    required String userId,
    bool protected = true,
  }) async {
    try {
      final req = RequestObject(
        uri: URIConstants.yogaRoutines,
        queryParameters: {'created_by': userId},
      );

      final res = await _api.get(req, protected: protected);

      final routines = res['yoga_routines'];
      if (routines is List) {
        final list = routines
            .map((e) =>
                e is Map ? Map<String, dynamic>.from(e) : <String, dynamic>{})
            .toList();
        await _writeCache(userId, list);
        return list;
      }

      return [];
    } catch (e) {
      throw Exception('Error fetching routines: $e');
    }
  }

  /// Cached-first — instant UI on every visit, including the very first
  /// load after registration. Returns the cached list immediately when
  /// present, or an empty list when not, and refreshes from the network
  /// in the background. Pass [awaitRefresh] true when the caller needs
  /// the freshest data and is willing to wait (e.g. pull-to-refresh).
  Future<List<Map<String, dynamic>>> fetchRoutinesCached({
    required String userId,
    bool protected = true,
    bool awaitRefresh = false,
  }) async {
    final raw = Globals.sharedPreferences.getString(_cacheKey(userId));
    List<Map<String, dynamic>>? cached;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          cached = decoded
              .map((e) =>
                  e is Map ? Map<String, dynamic>.from(e) : <String, dynamic>{})
              .toList();
        }
      } catch (_) {}
    }
    if (awaitRefresh) {
      try {
        final fresh = await fetchRoutines(userId: userId, protected: protected);
        if (fresh.isNotEmpty) return fresh;
      } catch (_) {
        // Fall through to cached.
      }
      return cached ?? <Map<String, dynamic>>[];
    }

    // ignore: unawaited_futures
    fetchRoutines(userId: userId, protected: protected).catchError(
      (Object e) {
        debugPrint('MyRoutinesService background refresh failed: $e');
        return <Map<String, dynamic>>[];
      },
    );
    return cached ?? <Map<String, dynamic>>[];
  }

  Future<bool> deleteRoutine({
    required int routineId,
    bool protected = true,
  }) async {
    try {
      final req = RequestObject(
        uri: '${URIConstants.deleteRoutine}/$routineId',
      );

      await _api.delete(req, protected: protected);
      return true;
    } catch (e) {
      throw Exception('Error deleting routine: $e');
    }
  }
}
