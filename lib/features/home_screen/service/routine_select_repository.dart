import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/request_from_uri.dart';
import '../model/yoga_pose.dart';
import '../model/yoga_routine.dart';
import 'routine_service.dart';
import 'yoga_service.dart';

class RoutineSelectBundle {
  const RoutineSelectBundle({
    required this.routines,
    required this.poseMap,
  });

  final List<YogaRoutine> routines;
  final Map<int, YogaPose> poseMap;
}

/// Same fetch/filter rules as legacy [RoutineSelectModal] — UI only changed.
class RoutineSelectRepository {
  static Future<List<int>> readAllowedDays() async {
    final jsonStr = Globals.sharedPreferences.getString('day_list_json');
    var days = <int>[];
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          days = decoded
              .map((e) {
                if (e is int) return e;
                if (e is num) return e.toInt();
                if (e is String) return int.tryParse(e) ?? -1;
                return -1;
              })
              .where((e) => e >= 1 && e <= 7)
              .toList();
        }
      } catch (_) {}
    }
    if (days.isEmpty) {
      final strList =
          Globals.sharedPreferences.getStringList('day_list') ?? const [];
      days = strList
          .map((s) => int.tryParse(s) ?? -1)
          .where((e) => e >= 1 && e <= 7)
          .toList();
    }
    return days;
  }

  static Future<RoutineSelectBundle> load({
    required String routinesEndpoint,
    required String yogaDetailsEndpoint,
    required List<int> displayDays,
  }) async {
    final routinesUri = _routinesUri(routinesEndpoint, displayDays);

    final cached = _loadCachedBundle(routinesUri);
    if (cached != null && cached.routines.isNotEmpty) {
      _refreshRoutineCachesInBackground(routinesUri);
      return cached;
    }

    try {
      final posesFuture = _fetchYogaDetails(yogaDetailsEndpoint);
      final decodedRoutines = await apiGetUri(
        routinesUri,
        timeout: const Duration(seconds: 15),
      );
      final rawRoutines = _decodeRoutinesList(decodedRoutines);
      final rawPoses = await posesFuture;
      return _buildBundle(rawRoutines, rawPoses, displayDays.length);
    } on TimeoutException {
      final fallback = _loadCachedBundle(routinesUri);
      if (fallback != null && fallback.routines.isNotEmpty) return fallback;
      throw Exception(
        'Connection timed out. Please check your network and try again.',
      );
    } catch (e) {
      debugPrint('RoutineSelectRepository.load: $e');
      final fallback = _loadCachedBundle(routinesUri);
      if (fallback != null && fallback.routines.isNotEmpty) return fallback;
      if (e is Exception) rethrow;
      throw Exception('Unable to load routines. Please try again.');
    }
  }

  static List<String> previewPoseTitles(
    YogaRoutine routine,
    Map<int, YogaPose> poseMap, {
    int max = 4,
  }) {
    final ids = _collectPoseIds(routine);
    return ids
        .map((id) => poseMap[id]?.title.trim())
        .whereType<String>()
        .where((t) => t.isNotEmpty)
        .take(max)
        .toList();
  }

  static List<int> _collectPoseIds(YogaRoutine routine) {
    final meta = routine.metadata;
    if (meta == null || meta.isEmpty) return const [];
    final ids = <int>[];
    final keys = meta.keys.toList()..sort();
    for (final key in keys) {
      final val = meta[key];
      if (val is! List) continue;
      for (final item in val) {
        if (item is int) {
          ids.add(item);
        } else if (item is Map) {
          final raw = item['yoga_id'] ?? item['id'];
          final id = raw is int ? raw : int.tryParse('$raw');
          if (id != null) ids.add(id);
        } else {
          final id = int.tryParse('$item');
          if (id != null) ids.add(id);
        }
      }
    }
    return ids;
  }

  static Uri _routinesUri(String endpoint, List<int> displayDays) {
    if (displayDays.isEmpty) return Uri.parse(endpoint);
    final base = Uri.parse(endpoint);
    final qp = Map<String, String>.from(base.queryParameters)
      ..['days'] = displayDays.join(',');
    return base.replace(queryParameters: qp);
  }

  static List<Map<String, dynamic>> _decodeRoutinesList(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final list = (decoded['data'] as List?) ??
          (decoded['yoga_routines'] as List?) ??
          const [];
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (decoded is List) {
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  static String? _userIdFromRoutinesUri(Uri routinesUri) {
    final userId = routinesUri.queryParameters['user_id'];
    return (userId == null || userId.isEmpty) ? null : userId;
  }

  static RoutineSelectBundle? _loadCachedBundle(Uri routinesUri) {
    if (!Get.isRegistered<RoutineService>()) return null;
    final userId = _userIdFromRoutinesUri(routinesUri);
    final rawRoutines =
        Get.find<RoutineService>().getCachedBasicRoutinesSync(userId: userId);
    if (rawRoutines.isEmpty) return null;
    final rawPoses = Get.isRegistered<YogaService>()
        ? Get.find<YogaService>().getCachedYogaMainSync()
        : const <Map<String, dynamic>>[];
    final daysLen = _parseDaysParam(routinesUri.queryParameters['days']);
    return _buildBundle(rawRoutines, rawPoses, daysLen);
  }

  static int _parseDaysParam(String? days) {
    if (days == null || days.isEmpty) return 0;
    return days.split(',').where((e) => e.trim().isNotEmpty).length;
  }

  static void _refreshRoutineCachesInBackground(Uri routinesUri) {
    if (Get.isRegistered<RoutineService>()) {
      unawaited(Get.find<RoutineService>().getBasicRoutines(
        userId: _userIdFromRoutinesUri(routinesUri),
      ));
    }
    if (Get.isRegistered<YogaService>()) {
      unawaited(Get.find<YogaService>().getYogaMain(protected: false));
    }
  }

  static Future<List<Map<String, dynamic>>> _fetchYogaDetails(
    String yogaDetailsEndpoint,
  ) async {
    try {
      var urlString = yogaDetailsEndpoint;
      final email = Globals.sharedPreferences.getString('email');
      if (email != null && email.isNotEmpty) {
        final uri = Uri.parse(urlString);
        final qp = Map<String, String>.from(uri.queryParameters);
        qp['email'] = email;
        urlString = uri.replace(queryParameters: qp).toString();
      }
      final posesData = await apiGetUri(
        Uri.parse(urlString),
        timeout: const Duration(seconds: 8),
      );
      if (posesData == null) return const [];
      final rawPoses = (posesData is Map<String, dynamic>)
          ? (posesData['data'] as List<dynamic>? ?? <dynamic>[])
          : <dynamic>[];
      return rawPoses
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      if (Get.isRegistered<YogaService>()) {
        return Get.find<YogaService>().getCachedYogaMainSync();
      }
      return const [];
    }
  }

  static RoutineSelectBundle _buildBundle(
    List<Map<String, dynamic>> rawRoutines,
    List<Map<String, dynamic>> rawPoses,
    int selectedDayCount,
  ) {
    final filteredRaw = (selectedDayCount > 0)
        ? rawRoutines
            .where((m) => _extractRoutineDaysCount(m) == selectedDayCount)
            .toList()
        : rawRoutines;

    final routines =
        filteredRaw.map((e) => YogaRoutine.fromJson(e)).toList();
    final poses = rawPoses.map((e) => YogaPose.fromJson(e)).toList();
    final poseMap = {for (final p in poses) p.id: p};
    return RoutineSelectBundle(routines: routines, poseMap: poseMap);
  }

  static int? _toIsoDay(dynamic v) {
    if (v == null) return null;
    if (v is int) {
      if (v >= 0 && v <= 6) {
        final iso = v == 0 ? 7 : v;
        return (iso >= 1 && iso <= 7) ? iso : null;
      }
      return (v >= 1 && v <= 7) ? v : null;
    }
    if (v is num) return _toIsoDay(v.toInt());
    final s = '$v'.trim().toLowerCase();
    final asInt = int.tryParse(s);
    if (asInt != null) return _toIsoDay(asInt);
    const byName = {
      'mon': 1,
      'monday': 1,
      'tue': 2,
      'tues': 2,
      'tuesday': 2,
      'wed': 3,
      'weds': 3,
      'wednesday': 3,
      'thu': 4,
      'thur': 4,
      'thurs': 4,
      'thursday': 4,
      'fri': 5,
      'friday': 5,
      'sat': 6,
      'saturday': 6,
      'sun': 7,
      'sunday': 7,
      '0': 7,
      '1': 1,
      '2': 2,
      '3': 3,
      '4': 4,
      '5': 5,
      '6': 6,
    };
    return byName[s];
  }

  static int _extractRoutineDaysCount(Map<String, dynamic> raw) {
    const arrayKeys = [
      'days',
      'day_ids',
      'weekday_ids',
      'weekdays',
      'available_days',
      'routine_days',
      'days_list',
      'daysList',
    ];
    for (final k in arrayKeys) {
      final v = raw[k];
      if (v is List && v.isNotEmpty) {
        final set = v.map(_toIsoDay).whereType<int>().toSet();
        if (set.isNotEmpty) return set.length;
      }
    }
    const singleKeys = [
      'day_id',
      'iso_weekday',
      'weekday_id',
      'weekday',
      'day',
      'week_day',
      'dayOfWeek',
      'dow',
    ];
    for (final k in singleKeys) {
      if (raw.containsKey(k)) {
        final d = _toIsoDay(raw[k]);
        if (d != null) return 1;
      }
    }
    final meta = raw['yoga_metadata'];
    if (meta is Map) {
      var count = 0;
      while (true) {
        final key = 'day ${count + 1}';
        if (!meta.containsKey(key)) break;
        final val = meta[key];
        if (val != null) {
          count++;
        } else {
          break;
        }
      }
      if (count > 0) return count;
    }
    return 0;
  }
}