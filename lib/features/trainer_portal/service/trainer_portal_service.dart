import 'package:dio/dio.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/auth/token_storage.dart';
import '../../../app/core/config/env_config.dart';
import '../../../app/core/config/globals.dart';

class TrainerPortalService {
  final Dio _dio = Dio(BaseOptions(baseUrl: EnvConfig.baseUrl));
  final TokenStorage _tokens = TokenStorage();

  String? get _token =>
      Globals.sharedPreferences.getString('trainer_access_token');
  String? get _refreshToken =>
      Globals.sharedPreferences.getString('trainer_refresh_token');

  Options get _authOptions => Options(headers: {
        'Authorization': 'Bearer ${_token ?? ''}',
        'Content-Type': 'application/json',
      });

  Future<bool> _refreshTrainerToken() async {
    final refresh = _refreshToken;
    if (refresh == null || refresh.isEmpty) return false;

    final deviceId = await _tokens.getOrCreateDeviceId();
    try {
      final res = await _dio.post(
        URIConstants.refreshToken,
        data: {
          'refresh_token': refresh,
          'device_id': deviceId,
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      final access = data['access_token']?.toString() ??
          data['access']?.toString() ??
          data['token']?.toString();
      final newRefresh =
          data['refresh_token']?.toString() ?? data['refresh']?.toString();
      if (access == null || access.isEmpty) return false;
      await Globals.sharedPreferences.setString('trainer_access_token', access);
      if (newRefresh != null && newRefresh.isNotEmpty) {
        await Globals.sharedPreferences
            .setString('trainer_refresh_token', newRefresh);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<T> _withAuthRetry<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      final code = e.response?.data is Map
          ? (e.response?.data as Map)['code']?.toString()
          : null;
      if (e.response?.statusCode == 401 &&
          code != 'CONCURRENT_LOGIN' &&
          code != 'DEVICE_MISMATCH' &&
          await _refreshTrainerToken()) {
        return request();
      }
      if (code == 'CONCURRENT_LOGIN' || code == 'DEVICE_MISMATCH') {
        await Globals.sharedPreferences.remove('trainer_access_token');
        await Globals.sharedPreferences.remove('trainer_refresh_token');
        await Globals.sharedPreferences.setBool('isTrainerLoggedIn', false);
      }
      rethrow;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final deviceId = await _tokens.getOrCreateDeviceId();
    final res = await _dio.post(
      URIConstants.trainerLogin,
      data: {
        'email': email,
        'password': password,
        'device_id': deviceId,
      },
    );
    final data = Map<String, dynamic>.from(res.data as Map);
    if (data['status'] != 'success') return false;

    final token = data['access_token']?.toString();
    final refresh = data['refresh_token']?.toString();
    final trainer = data['trainer'] as Map<String, dynamic>? ?? {};
    if (token == null || token.isEmpty) return false;

    await Globals.sharedPreferences.setString('trainer_access_token', token);
    if (refresh != null && refresh.isNotEmpty) {
      await Globals.sharedPreferences
          .setString('trainer_refresh_token', refresh);
    }
    await Globals.sharedPreferences.setBool('isTrainerLoggedIn', true);
    await Globals.sharedPreferences.setBool('isLoggedIn', false);
    await Globals.sharedPreferences
        .setInt('trainer_id', trainer['id'] as int? ?? 0);
    await Globals.sharedPreferences
        .setString('trainer_name', trainer['username']?.toString() ?? '');

    return true;
  }

  Future<List<Map<String, dynamic>>> fetchMembers({String search = ''}) async {
    final res = await _withAuthRetry(() => _dio.get(
          URIConstants.trainerMembers,
          queryParameters:
              search.trim().isEmpty ? null : {'search': search.trim()},
          options: _authOptions,
        ));
    final data = Map<String, dynamic>.from(res.data as Map);
    final members = (data['members'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return members;
  }

  Future<Map<String, dynamic>> fetchMemberActivity(String userId) async {
    final res = await _withAuthRetry(() => _dio.get(
          URIConstants.trainerMemberActivity(userId),
          options: _authOptions,
        ));
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> assignRoutine({
    required String userId,
    required int routineId,
  }) async {
    await _withAuthRetry(() => _dio.put(
          URIConstants.trainerAssignRoutine(userId),
          data: {'routine_id': routineId},
          options: _authOptions,
        ));
  }

  /// Same payload shape as the main app's custom routine (dates, days_list, yoga_metadata map).
  Future<Map<String, dynamic>> createAndAssignRoutine({
    required String userId,
    required Map<String, dynamic> payload,
  }) async {
    final res = await _withAuthRetry(() => _dio.post(
          URIConstants.trainerCreateAndAssignRoutine(userId),
          data: payload,
          options: _authOptions,
        ));
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<List<Map<String, dynamic>>> fetchTrainerRoutines() async {
    final res = await _withAuthRetry(() => _dio.get(
          URIConstants.trainerRoutines,
          options: _authOptions,
        ));
    final data = Map<String, dynamic>.from(res.data as Map);
    final list = (data['routines'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return list;
  }

  Future<Map<String, dynamic>> createTrainerRoutine({
    required Map<String, dynamic> payload,
  }) async {
    final res = await _withAuthRetry(() => _dio.post(
          URIConstants.trainerRoutines,
          data: payload,
          options: _authOptions,
        ));
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> updateTrainerRoutine({
    required int routineId,
    required Map<String, dynamic> payload,
  }) async {
    final res = await _withAuthRetry(() => _dio.put(
          URIConstants.trainerRoutineById(routineId),
          data: payload,
          options: _authOptions,
        ));
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> deleteTrainerRoutine({required int routineId}) async {
    await _withAuthRetry(() => _dio.delete(
          URIConstants.trainerRoutineById(routineId),
          options: _authOptions,
        ));
  }
}
