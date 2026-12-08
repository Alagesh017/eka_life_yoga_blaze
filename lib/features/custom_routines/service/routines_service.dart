import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';

class RoutinesService extends GetxService {
  final APIClient _api;

  RoutinesService(this._api);

  /// Same disk key as [MyRoutinesService] — both hit `/yoga-routines?created_by=`.
  static String _cacheKey(String userId) =>
      'yoga_routines_created_by_${userId.trim()}';

  List<Map<String, dynamic>>? _memCache(String uid) {
    final raw = Globals.sharedPreferences.getString(_cacheKey(uid));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) =>
                e is Map ? Map<String, dynamic>.from(e) : <String, dynamic>{})
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _writeCache(
      String userId, List<Map<String, dynamic>> list) async {
    if (list.isEmpty) return;
    try {
      await Globals.sharedPreferences.setString(
        _cacheKey(userId),
        jsonEncode(list),
      );
    } catch (e) {
      debugPrint('RoutinesService._writeCache: $e');
    }
  }

  /// Fetches routines for a given user ID (network only; updates cache on success).
  Future<List<Map<String, dynamic>>> fetchRoutines(
    String userId, {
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

  /// Returns cached list immediately when present, or an empty list when
  /// not. Refreshes from the network in the background. Pass
  /// [awaitRefresh] true when the caller needs the freshest data and is
  /// willing to wait on the network (e.g. pull-to-refresh).
  Future<List<Map<String, dynamic>>> fetchRoutinesCached(
    String userId, {
    bool protected = true,
    bool awaitRefresh = false,
  }) async {
    final cached = _memCache(userId);
    if (awaitRefresh) {
      try {
        final fresh = await fetchRoutines(userId, protected: protected);
        if (fresh.isNotEmpty) return fresh;
      } catch (_) {
        // Fall through to cached.
      }
      return cached ?? <Map<String, dynamic>>[];
    }

    // ignore: unawaited_futures
    fetchRoutines(userId, protected: protected).catchError(
      (Object e) {
        debugPrint('RoutinesService background refresh failed: $e');
        return <Map<String, dynamic>>[];
      },
    );
    return cached ?? <Map<String, dynamic>>[];
  }

  /// Deletes a routine by ID
  Future<bool> deleteRoutine(
    int routineId, {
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

  /// Extends the end date of a routine
  Future<Map<String, dynamic>> extendRoutineEndDate(
    int routineId,
    String newEndDate, {
    bool protected = true,
  }) async {
    try {
      final req = RequestObject(
        uri: URIConstants.extendRoutineEndDate(routineId),
        payload: {'end_date': newEndDate},
      );

      final res = await _api.put(req, protected: protected);
      return res;
    } catch (e) {
      throw Exception('Error extending routine: $e');
    }
  }
}
