// ignore_for_file: unnecessary_type_check, unused_local_variable

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../view/helpers/home_screen_utils.dart';
import 'routine_day_query.dart';

/// Built-in / basic routines service.
///
/// The basic routines payload is small but the call was previously fired
/// from TWO places on every home screen entry — once via this service
/// (Dio) and once via raw `package:http` in `home_screen.dart`. Both calls
/// would serially block UI updates if the network was slow.
///
/// We now cache the payload to SharedPreferences (keyed by user id when
/// present, since user-scoped routines include custom ones). Callers can
/// use [getBasicRoutinesCached] to render immediately and refresh in the
/// background.
class RoutineService extends GetxService {
  final APIClient _api;
  RoutineService(this._api);

  static const String _kCachePrefix = 'basic_routines_cache_';

  // In-memory cache keyed by userId ('' for the public/default scope).
  final Map<String, List<Map<String, dynamic>>> _memCache = {};

  String _cacheKeyFor(String? userId) =>
      '$_kCachePrefix${(userId ?? '').isEmpty ? 'public' : userId}';

  List<Map<String, dynamic>> _readCached(String? userId) {
    final key = userId ?? '';
    final mem = _memCache[key];
    if (mem != null) return mem;
    final raw = Globals.sharedPreferences.getString(_cacheKeyFor(userId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final list = List<Map<String, dynamic>>.from(decoded);
        _memCache[key] = list;
        return list;
      }
    } catch (_) {}
    return const [];
  }

  Future<void> _writeCached(
      String? userId, List<Map<String, dynamic>> data) async {
    if (data.isEmpty) return;
    final key = userId ?? '';
    _memCache[key] = data;
    try {
      await Globals.sharedPreferences
          .setString(_cacheKeyFor(userId), jsonEncode(data));
    } catch (e) {
      debugPrint('RoutineService._writeCached error: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getBasicRoutines(
      {bool protected = false, String? userId}) async {
    try {
      final isTestUser = Globals.sharedPreferences.getBool('is_test_user') ?? false;
      final queryParams = <String, dynamic>{};
      if (userId != null && userId.isNotEmpty) {
        queryParams['user_id'] = userId;
      }
      queryParams['is_test_user'] = isTestUser;
      final req = RequestObject(
        uri: URIConstants.builtinRoutines,
        queryParameters: queryParams,
      );
      final res = await _api.get(req, protected: protected);
      final data = res['data'];
      if (data is List) {
        final list = List<Map<String, dynamic>>.from(data);
        if (list.isNotEmpty) {
          await _writeCached(userId, list);
        }
        return list;
      }
      return const <Map<String, dynamic>>[];
    } catch (e) {
      debugPrint('Error fetching basic routines: $e');
      return const <Map<String, dynamic>>[];
    }
  }

  /// Synchronous cached read — never hits the network. Pair with a
  /// background [getBasicRoutines] call to refresh.
  List<Map<String, dynamic>> getCachedBasicRoutinesSync({String? userId}) {
    return _readCached(userId);
  }

  /// Stale-while-revalidate. Returns cache immediately when available;
  /// triggers a background refresh that overwrites the cache.
  ///
  /// Set [awaitRefresh] = true when the caller is an explicit user action
  /// (pull-to-refresh, post-upgrade return, page-open ensure-fresh) so the
  /// returned list reflects backend changes made from the web since last
  /// launch (new poses added to a routine's day slots, etc.).
  ///
  /// When [awaitRefresh] is true, the in-memory cache is DROPPED before
  /// the network call so the fetch is guaranteed to see the latest server
  /// rows (and not accidentally return a 10-minute-old in-memory snapshot
  /// if the network call happens to error out after returning cached data).
  Future<List<Map<String, dynamic>>> getBasicRoutinesCached({
    bool protected = false,
    String? userId,
    bool awaitRefresh = false,
  }) async {
    final cached = _readCached(userId);
    if (cached.isNotEmpty && !awaitRefresh) {
      // ignore: unawaited_futures
      getBasicRoutines(protected: protected, userId: userId);
      return cached;
    }
    if (awaitRefresh) {
      final key = userId ?? '';
      _memCache.remove(key);
    }
    final fresh = await getBasicRoutines(protected: protected, userId: userId);
    if (fresh.isNotEmpty) return fresh;
    return cached;
  }

  Future<void> clearCachedBasicRoutines() async {
    _memCache.clear();
    final keys = Globals.sharedPreferences
        .getKeys()
        .where((k) => k.startsWith(_kCachePrefix))
        .toList();
    for (final k in keys) {
      try {
        await Globals.sharedPreferences.remove(k);
      } catch (_) {}
    }
  }

  /// Merges (upserts) a single routine row into both the in-memory and
  /// SharedPreferences caches. Called by YogaService.getRoutineYogas()
  /// after it fetches a fresh routine payload, so the rest of the app
  /// (home dashboard, routine-select modal) sees the freshly-updated
  /// yoga_metadata without doing another list-level network round-trip.
  Future<void> mergeSingleRoutineIntoCache(
    Map<String, dynamic> routineRow, {
    String? userId,
  }) async {
    routineRow = HomeScreenUtils.deepCloneJsonMap(routineRow);
    final rid = routineRow['id'] ??
        routineRow['routine_yoga_id'] ??
        routineRow['routine_id'] ??
        routineRow['routineId'];
    final ridInt = int.tryParse('$rid');
    if (ridInt == null) return;

    final key = userId ?? '';
    final current = List<Map<String, dynamic>>.from(_readCached(userId));
    final existingIdx = current.indexWhere((r) {
      final crid = r['id'] ??
          r['routine_yoga_id'] ??
          r['routine_id'] ??
          r['routineId'];
      final cridInt = int.tryParse('$crid');
      return cridInt == ridInt;
    });
    if (existingIdx >= 0) {
      final merged = <String, dynamic>{
        ...current[existingIdx],
        ...routineRow,
      };
      current[existingIdx] = merged;
    } else {
      current.add(Map<String, dynamic>.from(routineRow));
    }
    await _writeCached(userId, current);
  }

  /// Fetches a SINGLE routine by ID directly from the backend, bypassing
  /// the list-level cache. Used when a screen needs INSTANT access to
  /// the latest `yoga_metadata` (e.g. right after an admin edits the
  /// routine's pose assignments via the web dashboard).
  ///
  /// The returned routine row is automatically merged into the list-level
  /// cache via [mergeSingleRoutineIntoCache] so other screens benefit
  /// from the freshness.
  Future<Map<String, dynamic>?> getSingleRoutine(
    int routineId, {
    bool protected = false,
    String? userId,
    int? isoWeekday,
    List<int>? dayPrefs,
    bool dayOnly = true,
  }) async {
    try {
      final isTestUser =
          Globals.sharedPreferences.getBool('is_test_user') ?? false;
      final qp = <String, dynamic>{
        'include_yoga': '1',
        'is_test_user': isTestUser,
        ...buildRoutineDayQueryParams(
          isoWeekday: isoWeekday,
          dayPrefs: dayPrefs,
          dayOnly: dayOnly,
        ),
      };
      if (userId != null && userId.isNotEmpty) {
        qp['user_id'] = userId;
      }
      final uri = '${URIConstants.builtinRoutines}/$routineId';
      final req = RequestObject(uri: uri, queryParameters: qp);
      final res = await _api.get(req, protected: protected);
      final data = res['data'];
      List arr = const [];
      if (data is List) {
        arr = data;
      } else if (res.containsKey('data') == false && data == null) {
        if (res is Map && (res['routine_yoga_id'] != null || res['id'] != null)) {
          arr = [res];
        }
      }
      if (arr.isEmpty || arr.first is! Map) {
        return null;
      }
      final routine = Map<String, dynamic>.from(arr.first as Map);
      await mergeSingleRoutineIntoCache(routine, userId: userId);
      return routine;
    } catch (e) {
      debugPrint('Error fetching single routine $routineId: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getUserRoutines(
      {bool protected = true}) async {
    try {
      const req = RequestObject(uri: URIConstants.fetchCustomRoutine);
      final res = await _api.get(req, protected: protected);
      final data = res['data'];
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      debugPrint(
          'Unexpected ${URIConstants.fetchCustomRoutine} payload: $data');
      return const <Map<String, dynamic>>[];
    } catch (e) {
      debugPrint('Error fetching user routines: $e');
      return const <Map<String, dynamic>>[];
    }
  }
}
