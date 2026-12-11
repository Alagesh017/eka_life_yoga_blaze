import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';

class HomeService extends GetxService {
  final APIClient _api;

  HomeService(this._api);

  // ISO weekday metadata used everywhere in the app (Mon=1 .. Sun=7).
  // This is invariant data — the /day endpoint just echoes it back. We keep
  // a hardcoded copy so the home screen's day strip can still render when
  // the device is offline, the request times out, or the user just signed
  // in via Google and we haven't cached the response yet.
  static const List<Map<String, dynamic>> _staticDays = [
    {'id': 1, 'day_name': 'Monday', 'short_name': 'Mon'},
    {'id': 2, 'day_name': 'Tuesday', 'short_name': 'Tue'},
    {'id': 3, 'day_name': 'Wednesday', 'short_name': 'Wed'},
    {'id': 4, 'day_name': 'Thursday', 'short_name': 'Thu'},
    {'id': 5, 'day_name': 'Friday', 'short_name': 'Fri'},
    {'id': 6, 'day_name': 'Saturday', 'short_name': 'Sat'},
    {'id': 7, 'day_name': 'Sunday', 'short_name': 'Sun'},
  ];

  static const String _kDaysCacheKey = 'days_cache_json';

  List<Map<String, dynamic>> _readCachedDays() {
    final cached = Globals.sharedPreferences.getString(_kDaysCacheKey);
    if (cached == null || cached.isEmpty) return const [];
    try {
      final decoded = jsonDecode(cached);
      if (decoded is List) {
        return List<Map<String, dynamic>>.from(decoded);
      }
    } catch (_) {}
    return const [];
  }

  Future<void> _writeCachedDays(List<Map<String, dynamic>> days) async {
    if (days.isEmpty) return;
    try {
      await Globals.sharedPreferences
          .setString(_kDaysCacheKey, jsonEncode(days));
    } catch (_) {}
  }

  /// Synchronous: returns the cached days, or the hardcoded ISO weekday
  /// list if there's nothing cached yet. Never touches the network so it's
  /// safe to call on the critical render path.
  List<Map<String, dynamic>> getDaysSync() {
    final cached = _readCachedDays();
    if (cached.isNotEmpty) return cached;
    return List<Map<String, dynamic>>.from(_staticDays);
  }

  Future<List<Map<String, dynamic>>> getDays({bool protected = false}) async {
    try {
      const req = RequestObject(uri: URIConstants.days);
      final res = await _api.get(req, protected: protected);
      final data = res['data'];
      if (data is List) {
        final list = List<Map<String, dynamic>>.from(data);
        if (list.isNotEmpty) {
          await _writeCachedDays(list);
          return list;
        }
      }
    } catch (e) {
      debugPrint('HomeService.getDays(): API failed, falling back. Error: $e');
    }

    // API failed or returned an empty list. Try the cache first (so that
    // localized day names from the backend are preserved if we ever had
    // them), then fall back to the static ISO weekday list.
    final cached = _readCachedDays();
    if (cached.isNotEmpty) return cached;

    return List<Map<String, dynamic>>.from(_staticDays);
  }

  Future<List<Map<String, dynamic>>> getDaysCached(
      {bool protected = false}) async {
    const etagKey = 'days_etag';
    const cacheKey = 'days_cache_json';

    final existingEtag = Globals.sharedPreferences.getString(etagKey);
    final headers = <String, String>{};
    if (existingEtag != null && existingEtag.isNotEmpty) {
      headers['If-None-Match'] = existingEtag;
    }

    try {
      final req = RequestObject(uri: URIConstants.days, headers: headers);
      final res = await _api.get(req, protected: protected);

      final data = res['data'];
      if (data is List) {
        final list = List<Map<String, dynamic>>.from(data);
        await Globals.sharedPreferences.setString(cacheKey, jsonEncode(list));

        return list;
      }

      final cached = Globals.sharedPreferences.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached) as List<dynamic>;
        return List<Map<String, dynamic>>.from(decoded);
      }
      return <Map<String, dynamic>>[];
    } catch (e) {
      final cached = Globals.sharedPreferences.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        try {
          final decoded = jsonDecode(cached) as List<dynamic>;
          return List<Map<String, dynamic>>.from(decoded);
        } catch (_) {}
      }
      debugPrint('Error fetching days (cached): $e');
      return <Map<String, dynamic>>[];
    }
  }

  /// Combined home dashboard week: yoga_metadata, meditation_weekly, steps_daily.
  Future<Map<String, dynamic>?> getHomeWeeklyProgress({
    String tz = 'UTC',
    DateTime? weekStart,
    bool protected = true,
  }) async {
    try {
      final queryParams = <String, String>{'tz': tz};
      if (weekStart != null) {
        queryParams['week_start'] =
            '${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';
      }
      final res = await _api.get(
        RequestObject(
          uri: URIConstants.homeWeeklyProgress,
          queryParameters: queryParams,
        ),
        protected: protected,
      );
      if (res['success'] == true) {
        return Map<String, dynamic>.from(res as Map);
      }
    } catch (e) {
      debugPrint('Error fetching home weekly progress: $e');
    }
    return null;
  }

  /// Past days' step totals for the home 7-day chart (JWT user, no path user_id).
  Future<Map<String, dynamic>?> getHomeStepsWeek({
    String tz = 'UTC',
    DateTime? weekStart,
    bool protected = true,
  }) async {
    try {
      final queryParams = <String, String>{'tz': tz};
      if (weekStart != null) {
        queryParams['week_start'] =
            '${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';
      }
      final res = await _api.get(
        RequestObject(
          uri: URIConstants.homeStepsWeek,
          queryParameters: queryParams,
        ),
        protected: protected,
      );
      if (res['success'] == true) {
        return Map<String, dynamic>.from(res as Map);
      }
    } catch (e) {
      debugPrint('Error fetching home steps week: $e');
    }
    return null;
  }

  /// Historical average daily calories burned (yoga + steps).
  Future<Map<String, dynamic>?> getAverageDailyCalories({
    String tz = 'UTC',
    bool protected = true,
  }) async {
    try {
      final res = await _api.get(
        RequestObject(
          uri: URIConstants.homeAverageDailyCalories,
          queryParameters: {'tz': tz},
        ),
        protected: protected,
      );
      if (res['success'] == true) {
        return Map<String, dynamic>.from(res as Map);
      }
    } catch (e) {
      debugPrint('Error fetching average daily calories: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getYogaMainData({
    required String userId,
    String tz = 'UTC',
    String? date,
    bool protected = true,
  }) async {
    try {
      final uri = URIConstants.yogadataUser(userId);
      final queryParams = <String, String>{'tz': tz};
      if (date != null && date.isNotEmpty) queryParams['date'] = date;
      final req = RequestObject(uri: uri, queryParameters: queryParams);
      final res = await _api.get(req, protected: protected);
      return res;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      debugPrint('Error fetching yoga main data: $e');
      return null;
    } catch (e) {
      debugPrint('Error fetching yoga main data: $e');
      return null;
    }
  }

  /// Current user profile including day_list and selected_routine (org/web updates).
  Future<Map<String, dynamic>?> fetchUserProgramProfile(String userId) async {
    if (userId.isEmpty) return null;
    try {
      final path = URIConstants.userById(Uri.encodeComponent(userId));
      final res = await _api.get(RequestObject(uri: path), protected: true);
      if (res['status'] == 'success' && res['user'] is Map) {
        return Map<String, dynamic>.from(res['user'] as Map);
      }
    } catch (e) {
      debugPrint('fetchUserProgramProfile: $e');
    }
    return null;
  }
}
