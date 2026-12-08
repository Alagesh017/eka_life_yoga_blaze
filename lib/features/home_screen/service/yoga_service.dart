// ignore_for_file: unnecessary_type_check

import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import 'routine_day_query.dart';
import 'routine_service.dart';

/// Yoga catalog service.
///
/// `/yoga_data_main` returns a large catalog payload. On a cold network it
/// can dominate home-screen bootstrap time (we've seen ~58s in the logs).
///
/// To keep the home screen feeling instant we:
///   1. Persist the last successful response to SharedPreferences.
///   2. Expose [getYogaMainCached] which returns the cached payload
///      immediately (in-memory if we have it, otherwise from prefs) and
///      lets the caller refresh the network copy in the background.
///
/// The bytes here are static catalog data (yoga moves, MET values, asset
/// paths). They change on backend deploys, not per-user, so a stale-while-
/// revalidate cache is the correct trade-off — users see content right
/// away and any new fields populate on the next bootstrap.
class YogaService extends GetxService {
  final APIClient _api;
  YogaService(this._api);

  static const String _kCacheKey = 'yoga_main_cache_json';

  // In-memory snapshot so repeated reads in the same session don't even
  // hit SharedPreferences. Cleared by clearCachedYogaMain().
  List<Map<String, dynamic>>? _memCache;

  List<Map<String, dynamic>> _readCachedYogaMain() {
    if (_memCache != null) return _memCache!;
    final raw = Globals.sharedPreferences.getString(_kCacheKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final list = List<Map<String, dynamic>>.from(decoded)
            .map((r) => Map<String, dynamic>.from(r))
            .map(_normalizeYogaRecord)
            .toList();
        _memCache = list;
        return list;
      }
    } catch (_) {}
    return const [];
  }

  Future<void> _writeCachedYogaMain(List<Map<String, dynamic>> data) async {
    if (data.isEmpty) return;
    _memCache = data;
    try {
      await Globals.sharedPreferences.setString(_kCacheKey, jsonEncode(data));
    } catch (e) {
      debugPrint('YogaService._writeCachedYogaMain error: $e');
    }
  }

  /// Direct network fetch. Use [getYogaMainCached] from the home flow so
  /// the user sees data immediately and the network fetch happens in the
  /// background.
  Future<List<Map<String, dynamic>>> getYogaMain(
      {bool protected = true}) async {
    try {
      final email = Globals.sharedPreferences.getString('email');
      // `/yoga_data_main` is completed-activity data, not the yoga catalog.
      // The routine UI needs the master yoga records (title, image, video).
      const uri = '/yoga_main';
      final uriWithEmail = email != null && email.isNotEmpty
          ? '$uri?email=${Uri.encodeComponent(email)}'
          : uri;
      final req = RequestObject(uri: uriWithEmail);
      final res = await _api.get(req, protected: protected);
      final data = res['data'];
      if (data is List) {
        final list = List<Map<String, dynamic>>.from(data)
            .map((r) => Map<String, dynamic>.from(r))
            .map(_normalizeYogaRecord)
            .toList();
        if (list.isNotEmpty) {
          await _writeCachedYogaMain(list);
        }
        return list;
      }
      return const <Map<String, dynamic>>[];
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return const <Map<String, dynamic>>[];
      }
      debugPrint('Error fetching yoga main: $e');
      return const <Map<String, dynamic>>[];
    } catch (e) {
      debugPrint('Error fetching yoga main: $e');
      return const <Map<String, dynamic>>[];
    }
  }

  /// Fetch ALL yogas available in a specific routine, including the
  /// routine's yoga_metadata (day slots) and enriched yoga_details.
  ///
  /// Hits `/yoga-routines/basic/{routineId}?include_yoga=1&is_test_user=...`
  /// with an optional `user_id` scope so user-created custom routines
  /// (e.g. routine 145) are returned alongside built-in ones.
  ///
  /// Unlike the list-level cache, this call ALWAYS fetches from the network
  /// first (when [forceRefresh] is true, the default) so edits made in the
  /// web admin (adding / removing / reordering poses in a routine's day
  /// slots) show up INSTANTLY in the UI instead of waiting for the stale
  /// list-level cache to expire.
  ///
  /// The returned Map has the same shape as `RoutineDetailController`
  /// expects: `{id, routine_yoga_name, yoga_metadata, yoga_details, ...}`.
  ///
  /// On success the routine row is also pushed into the RoutineService
  /// caches via the shared-prefs sync layer so other screens that read
  /// the routines list (home dashboard, routine-select modal) also see
  /// the updated metadata without a second fetch.
  Future<Map<String, dynamic>?> getRoutineYogas(
    int routineId, {
    bool protected = false,
    String? userId,
    bool forceRefresh = true,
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
      final uri = '/yoga-routines/basic/$routineId';
      final req = RequestObject(uri: uri, queryParameters: qp);
      final res = await _api.get(req, protected: protected);
      final data = res['data'];
      List arr = const [];
      if (data is List) {
        arr = data;
      } else if (res.containsKey('data') == false && data == null) {
        if (res is Map && res['routine_yoga_id'] != null) {
          arr = [res];
        }
      }
      if (arr.isEmpty || arr.first is! Map) {
        return null;
      }
      final Map<String, dynamic> routine =
          Map<String, dynamic>.from(arr.first as Map);

      if (forceRefresh) {
        await clearCachedYogaMain();
      }

      final rawDetails = routine['yoga_details'];
      if (rawDetails is Map) {
        final merged = List<Map<String, dynamic>>.from(_readCachedYogaMain());
        for (final entry in rawDetails.entries) {
          final val = entry.value;
          if (val is! Map) continue;
          final row = Map<String, dynamic>.from(val);
          final normalized = _normalizeYogaRecord(row);
          final id = normalized['id'] ?? normalized['yoga_id'];
          final idInt = id is int ? id : int.tryParse('$id');
          if (idInt != null) {
            final existingIdx = merged.indexWhere((r) {
              final rid = r['id'] ?? r['yoga_id'];
              final ridInt = rid is int ? rid : int.tryParse('$rid');
              return ridInt == idInt;
            });
            if (existingIdx >= 0) {
              merged[existingIdx] = {...merged[existingIdx], ...normalized};
            } else {
              merged.add(normalized);
            }
          }
        }
        await _writeCachedYogaMain(merged);
      }

      _syncRoutineIntoRoutineServiceCache(routine, userId: userId);

      return routine;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      debugPrint('Error fetching routine yogas $routineId: $e');
      return null;
    } catch (e) {
      debugPrint('Error fetching routine yogas $routineId: $e');
      return null;
    }
  }

  /// Pushes an updated routine row into the parallel RoutineService
  /// caches (mem + SharedPreferences) so callers that read from
  /// `RoutineService` (home dashboard, select modal) see the same
  /// fresh yoga_metadata without doing a second network round-trip.
  void _syncRoutineIntoRoutineServiceCache(
    Map<String, dynamic> routineRow, {
    String? userId,
  }) {
    try {
      if (!Get.isRegistered<RoutineService>()) return;
      final routineSvc = Get.find<RoutineService>();
      routineSvc.mergeSingleRoutineIntoCache(routineRow, userId: userId);
    } catch (e) {
      debugPrint('[YogaService] sync to RoutineService failed: $e');
    }
  }

  /// Fetch one yoga's current details. Routine payloads intentionally contain
  /// only `yoga_id`, so screens use this when a pose is not in the catalog
  /// cache (for example, immediately after an admin adds a new pose).
  ///
  /// After a successful fetch the record is merged into both the in-memory
  /// and SharedPreferences catalog cache so the next caller (any screen)
  /// gets the enriched row without a second network round-trip.
  Future<Map<String, dynamic>?> getYogaById(int yogaId,
      {bool protected = true, bool updateCache = true}) async {
    try {
      final email = Globals.sharedPreferences.getString('email');
      final uri = email != null && email.isNotEmpty
          ? '/yoga_main/$yogaId?email=${Uri.encodeComponent(email)}'
          : '/yoga_main/$yogaId';
      final res = await _api.get(
        RequestObject(uri: uri),
        protected: protected,
      );
      final raw = res['data'];
      Map<String, dynamic>? data;
      if (raw is Map<String, dynamic>) {
        data = raw;
      } else if (raw is Map) {
        data = Map<String, dynamic>.from(raw);
      }
      if (data == null) return null;

      final normalized = _normalizeYogaRecord(data);

      if (updateCache) {
        final current = _readCachedYogaMain();
        final merged = List<Map<String, dynamic>>.from(current);
        final existingIdx = merged.indexWhere((r) {
          final id = r['id'] ?? r['yoga_id'];
          final idInt = id is int ? id : int.tryParse('$id');
          return idInt == yogaId;
        });
        if (existingIdx >= 0) {
          merged[existingIdx] = {...merged[existingIdx], ...normalized};
        } else {
          merged.add(normalized);
        }
        await _writeCachedYogaMain(merged);
      }

      return normalized;
    } catch (e) {
      debugPrint('Error fetching yoga $yogaId: $e');
      return null;
    }
  }

  /// Returns the cached catalog (memory > disk) without ever touching the
  /// network. Use this on screens that need to render NOW; pair it with a
  /// background [getYogaMain] call to keep the cache fresh.
  List<Map<String, dynamic>> getCachedYogaMainSync() {
    return _readCachedYogaMain();
  }

  /// Stale-while-revalidate helper. Returns whatever we have cached
  /// immediately, then triggers (and awaits if [awaitRefresh] is true) a
  /// background refresh that updates the cache.
  ///
  /// When [awaitRefresh] is true the in-memory snapshot is cleared BEFORE
  /// issuing the network call, so a fresh payload is always fetched from
  /// the backend (not served from the in-memory layer that might be
  /// holding stale rows from just after the app launched). This is what
  /// makes newly-added / edited poses show up instantly when the user
  /// pulls to refresh.
  Future<List<Map<String, dynamic>>> getYogaMainCached({
    bool protected = true,
    bool awaitRefresh = false,
  }) async {
    final cached = _readCachedYogaMain();
    if (cached.isNotEmpty && !awaitRefresh) {
      // ignore: unawaited_futures
      getYogaMain(protected: protected);
      return cached;
    }
    if (awaitRefresh) {
      _memCache = null;
    }
    final fresh = await getYogaMain(protected: protected);
    if (fresh.isNotEmpty) return fresh;
    return cached;
  }

  Future<void> clearCachedYogaMain() async {
    _memCache = null;
    try {
      await Globals.sharedPreferences.remove(_kCacheKey);
    } catch (_) {}
  }

  /// Normalizes a single yoga catalog row to the shape the Flutter UI
  /// expects. The backend `YogaMain.to_dict()` uses column names like
  /// `imagePath`/`videoPath`, but every widget reads `image_url`/`video_url`.
  /// This helper also copies `id` → `yoga_id` (and vice versa) so callers
  /// that use either key work consistently.
  static Map<String, dynamic> _normalizeYogaRecord(Map<String, dynamic> r) {
    final out = Map<String, dynamic>.from(r);

    final id = out['id'] ?? out['yoga_id'];
    if (id != null) {
      out['id'] = id;
      out['yoga_id'] = id;
    }

    final img = out['image_url'] ?? out['imagePath'] ?? out['image_path'];
    if (img != null) {
      out['image_url'] = img;
      out['imagePath'] = img;
      out['image_path'] = img;
    }

    final vid = out['video_url'] ?? out['videoPath'] ?? out['video_path'];
    if (vid != null) {
      out['video_url'] = vid;
      out['videoPath'] = vid;
      out['video_path'] = vid;
    }

    final title = out['title'] ?? out['yoga_name'];
    if (title != null) {
      out['title'] = title;
      out['yoga_name'] = title;
    }

    return out;
  }
}
