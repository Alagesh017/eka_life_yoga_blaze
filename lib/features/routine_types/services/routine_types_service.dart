import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../modal/routine_types_modal.dart';

class RoutineTypesService extends GetxService {
  final APIClient _api;

  RoutineTypesService(this._api);

  static const String _kCacheKey = 'routine_types_cache_json_v1';

  List<RoutineTypeModel>? _readCache() {
    final raw = Globals.sharedPreferences.getString(_kCacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => RoutineTypeModel.fromMap(
                  Map<String, dynamic>.from(e as Map),
                ))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _writeCache(List<RoutineTypeModel> list) async {
    if (list.isEmpty) return;
    try {
      await Globals.sharedPreferences.setString(
        _kCacheKey,
        jsonEncode(list.map((e) => e.toMap()).toList()),
      );
    } catch (e) {
      debugPrint('RoutineTypesService._writeCache: $e');
    }
  }

  Future<List<RoutineTypeModel>> fetchRoutineTypes() async {
    try {
      final res = await _api.get(
        const RequestObject(uri: URIConstants.routineFetch),
        protected: false,
      );
      if (res['data'] is List) {
        final List dataList = res['data'];

        final result = dataList
            .map(
              (e) => RoutineTypeModel.fromMap(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList();
        await _writeCache(result);
        return result;
      }
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return [];
      rethrow;
    }
  }

  /// Instant UI on every open. When a cache exists we return it
  /// synchronously and refresh in the background. When no cache exists
  /// (first launch right after registration) we still return immediately
  /// with an empty list so the spinner drops; the background fetch
  /// populates the list when (and if) the network responds. The previous
  /// behaviour `await fetchRoutineTypes()` blocked for the full 4s
  /// connection timeout when the backend was unreachable.
  Future<List<RoutineTypeModel>> fetchRoutineTypesCached() async {
    final cached = _readCache();
    // ignore: unawaited_futures
    fetchRoutineTypes().catchError((Object e) {
      debugPrint('RoutineTypesService background refresh failed: $e');
      return <RoutineTypeModel>[];
    });
    return cached ?? <RoutineTypeModel>[];
  }
}
