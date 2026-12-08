// ignore_for_file: control_flow_in_finally

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/env_config.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/http_client_interface/request_from_uri.dart';

class RoutineDetailController extends GetxController {
  final int routineId;
  final String? selectedDayKey;
  final String? userId;

  final isLoading = true.obs;
  final errorMessage = ''.obs;

  final RxList<Map<String, dynamic>> yogaNames = <Map<String, dynamic>>[].obs;

  final RxMap<int, Map<String, dynamic>> yogaDetails =
      <int, Map<String, dynamic>>{}.obs;

  String? routineImageUrl;

  bool _disposed = false;
  bool _hasFetched = false;
  DateTime? _lastFetchTime;

  RoutineDetailController(
    this.routineId, {
    this.selectedDayKey,
    this.userId,
  });

  static String _cacheKey(int routineId, String? userId) {
    final uid = (userId ?? '').trim();
    return uid.isEmpty
        ? 'routine_detail_v1_$routineId'
        : 'routine_detail_v1_${routineId}_$uid';
  }

  @override
  void onInit() {
    super.onInit();
    fetchRoutineData();
  }

  @override
  void onClose() {
    _disposed = true;
    super.onClose();
  }

  List<String> get allYogaNames => yogaNames
      .map((e) => (e['yoga_name'] ?? '').toString())
      .where((s) => s.isNotEmpty)
      .toList();

  String _normalizeKey(String s) {
    final withoutNbsp = s.replaceAll('\u00A0', ' ');
    final collapsed = withoutNbsp.replaceAll(RegExp(r'\s+'), ' ');
    return collapsed.trim().toLowerCase();
  }

  int? _parseDayNumber(String key) {
    final m = RegExp(r'day\s+(\d+)', caseSensitive: false)
        .firstMatch(_normalizeKey(key));
    return m != null ? int.tryParse(m.group(1)!) : null;
  }

  String? _mapToAvailableDayKey(
    Map<String, dynamic> normalizedMeta,
    String wantedNormalizedKey,
  ) {
    if (normalizedMeta.containsKey(wantedNormalizedKey)) {
      return wantedNormalizedKey;
    }

    final nums = normalizedMeta.keys
        .map(_parseDayNumber)
        .whereType<int>()
        .toList()
      ..sort();
    if (nums.isEmpty) return null;

    final w = _parseDayNumber(wantedNormalizedKey) ?? 1;
    final idx = (w - 1) % nums.length;
    final mappedNum = nums[idx];
    final mappedKey = _normalizeKey('day $mappedNum');

    return mappedKey;
  }

  RequestObject _buildSingleRoutineRequest() {
    final qp = <String, dynamic>{
      'include_yoga': '1',
      'is_test_user':
          (Globals.sharedPreferences.getBool('is_test_user') ?? false).toString(),
    };
    if ((userId ?? '').isNotEmpty) qp['user_id'] = userId!;
    return RequestObject(
      uri: URIConstants.builtinRoutineById(routineId),
      queryParameters: qp,
      timeout: const Duration(seconds: 8),
    );
  }

  /// Reads the cached payload (a `data[0]` envelope identical to the API's)
  /// from SharedPreferences. Used to paint the screen synchronously while a
  /// network refresh runs in the background.
  Map<String, dynamic>? _readCachedPayload() {
    final raw =
        Globals.sharedPreferences.getString(_cacheKey(routineId, userId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  Future<void> _writeCachedPayload(Map<String, dynamic> payload) async {
    try {
      await Globals.sharedPreferences.setString(
        _cacheKey(routineId, userId),
        jsonEncode(payload),
      );
    } catch (e) {
      debugPrint('[RoutineDetailController] cache write failed: $e');
    }
  }

  /// Loads routine detail with a strict "never block on network for the
  /// first paint" rule. Steps:
  ///   1. Hydrate from disk cache synchronously (if present).
  ///   2. Drop `isLoading` immediately — the UI can render now.
  ///   3. Fire the network refresh in the background.
  ///
  /// First-ever launch (no cache): we still issue the request but with a 4s
  /// timeout (matching APIClient) so the shimmer can't hang for 10s when
  /// the backend is unreachable.
  ///
  /// Set [forceRefresh] = true for explicit user-triggered actions like
  /// pull-to-refresh. This clears BOTH the in-memory guard flags and the
  /// SharedPreferences cached payload BEFORE issuing the network call,
  /// so newly-added poses and updated yoga_metadata always show up
  /// instantly without waiting for any cooldown window.
  Future<void> fetchRoutineData({bool forceRefresh = false}) async {
    if (_disposed) return;

    if (forceRefresh) {
      _hasFetched = false;
      _lastFetchTime = null;
      try {
        await Globals.sharedPreferences.remove(_cacheKey(routineId, userId));
      } catch (_) {}
    }

    // Skip if already fetched recently (within 5 minutes to reduce API load).
    // This cooldown is only applied to the lazy/background refresh path —
    // explicit user refresh requests (forceRefresh) ALWAYS hit the network.
    if (!forceRefresh &&
        _hasFetched &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) <
            const Duration(minutes: 5)) {
      if (isLoading.value) {
        isLoading.value = false;
      }
      return;
    }

    final cached = _readCachedPayload();
    final hasCache = cached != null;
    if (hasCache) {
      _applyPayload(cached);
      isLoading.value = false;
    }

    errorMessage.value = '';

    try {
      final request = _buildSingleRoutineRequest();
      final body = await resolveApiClient().get(request);

      if (_disposed) return;

      if (body != null) {

        final List<dynamic> arr = (body is Map && body['data'] is List)
            ? (body['data'] as List)
            : const [];

        if (arr.isEmpty || arr.first is! Map) {
          if (!hasCache) errorMessage.value = 'No routine data';
          return;
        }

        final Map<String, dynamic> data =
            Map<String, dynamic>.from(arr.first as Map);

        _applyPayload(data);
        // ignore: unawaited_futures
        _writeCachedPayload(data);

        _hasFetched = true;
        _lastFetchTime = DateTime.now();
      } else {
        if (!hasCache) errorMessage.value = 'Routine not found';
      }
    } catch (e) {
      if (_disposed) return;
      // If we already painted from cache, swallow the error — the user is
      // looking at slightly stale but valid data. Only surface errors when
      // there is nothing on screen to fall back to.
      if (!hasCache) {
        errorMessage.value = 'Error: $e';
      } else {
        debugPrint('[RoutineDetailController] background refresh failed: $e');
      }
    } finally {
      if (_disposed) return;
      isLoading.value = false;
    }
  }

  /// Parses a `/yoga-routines/basic/:id` payload into observable state. Used
  /// for both the disk-cache hydration path and the network response path,
  /// so the two stay in sync.
  void _applyPayload(Map<String, dynamic> data) {
    final img = data['image_url'];
    if (img is String && img.isNotEmpty) {
      routineImageUrl = img;
    } else {
      final imgPath = data['image_path'];
      if (imgPath is String && imgPath.isNotEmpty) {
        final cleanPath =
            imgPath.startsWith('/') ? imgPath.substring(1) : imgPath;
        routineImageUrl = '${EnvConfig.imageBaseUrl}/$cleanPath';
      } else {
        routineImageUrl = null;
      }
    }

    final Map<int, Map<String, dynamic>> detailsOut = {};
    final rawDetails = data['yoga_details'];
    if (rawDetails is Map) {
      for (final entry in rawDetails.entries) {
        final key = entry.key;
        final val = entry.value;
        if (val is Map) {
          final int? idFromKey = int.tryParse('$key');
          final int? idFromVal = (val['id'] is int)
              ? val['id'] as int
              : int.tryParse('${val['id']}');
          final int? yogaId = idFromKey ?? idFromVal;
          if (yogaId != null) {
            final map = Map<String, dynamic>.from(val);
            map['yoga_name'] = (map['title'] ?? '').toString();
            map['met'] = map['met_value'];
            map['image_path'] = map['imagePath'];
            map['video_path'] = map['videoPath'];
            detailsOut[yogaId] = map;
          }
        }
      }
    }

    final metaEnriched = data['yoga_metadata_enriched'];
    final meta =
        (metaEnriched is Map) ? metaEnriched : (data['yoga_metadata'] as Map?);

    final List<Map<String, dynamic>> itemsOut = [];
    if (meta is Map) {
      final normalized = <String, dynamic>{};
      final originalKeyForNormalized = <String, String>{};
      meta.forEach((k, v) {
        final nk = _normalizeKey('$k');
        normalized[nk] = v;
        originalKeyForNormalized.putIfAbsent(nk, () => '$k');
      });

      final String? wanted =
          (selectedDayKey != null && selectedDayKey!.trim().isNotEmpty)
              ? _normalizeKey(selectedDayKey!)
              : null;

      Iterable<MapEntry<String, dynamic>> entries;
      if (wanted == null) {
        entries = normalized.entries;
      } else {
        final mapped = _mapToAvailableDayKey(normalized, wanted);
        if (mapped != null && normalized.containsKey(mapped)) {
          entries = [MapEntry(mapped, normalized[mapped])];
        } else {
          entries = const [];
        }
      }

      for (final e in entries) {
        final String displayDay = originalKeyForNormalized[e.key] ?? e.key;
        final value = e.value;
        if (value is List) {
          for (final it in value) {
            if (it is Map) {
              final int? yogaId = (it['yoga_id'] is int)
                  ? it['yoga_id'] as int
                  : (it['yoga_detail'] is Map &&
                          (it['yoga_detail']['id'] is int)
                      ? it['yoga_detail']['id'] as int
                      : int.tryParse('${it['yoga_id']}'));

              final int sets = (it['sets'] is int)
                  ? it['sets'] as int
                  : int.tryParse('${it['sets']}') ?? 1;
              final int seconds = (it['seconds'] is int)
                  ? it['seconds'] as int
                  : int.tryParse('${it['seconds']}') ?? 0;

              String name = '';
              if (it['yoga_detail'] is Map &&
                  (it['yoga_detail']['title'] != null)) {
                name = '${it['yoga_detail']['title']}'.trim();
              } else if (yogaId != null &&
                  detailsOut[yogaId]?['title'] != null) {
                name = '${detailsOut[yogaId]!['title']}'.trim();
              }
              if (name.isEmpty && yogaId != null) {
                name = 'Yoga $yogaId';
              }

              itemsOut.add({
                'yoga_name': name,
                'yoga_id': yogaId,
                'sets': sets,
                'seconds': seconds,
                'day': displayDay,
              });
            }
          }
        }
      }
    }

    yogaDetails.assignAll(detailsOut);
    yogaNames.assignAll(itemsOut);
  }
}
