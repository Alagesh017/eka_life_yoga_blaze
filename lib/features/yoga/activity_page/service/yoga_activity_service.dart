// ignore_for_file: unnecessary_type_check

import 'package:intl/intl.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../../app/core/api_end_points/uri_constants.dart';
import '../../../../app/core/config/env_config.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../../app/core/http_client_interface/models/request_object.dart';

/// How to load yoga activity for a subject user (self vs staff viewing a member).
enum YogaActivityStaffApi { none, memberAppStaff, trainerToken }

class YogaActivityService extends GetxService {
  final APIClient _api;
  final YogaActivityStaffApi staffApi;

  YogaActivityService(
    this._api, {
    this.staffApi = YogaActivityStaffApi.none,
  });

  Future<dynamic> _getJson(
    String uri, {
    Map<String, String> queryParameters = const {},
  }) async {
    if (staffApi == YogaActivityStaffApi.trainerToken) {
      final token =
          Globals.sharedPreferences.getString('trainer_access_token') ?? '';
      final dio = Dio(BaseOptions(baseUrl: EnvConfig.baseUrl));
      final res = await dio.get(
        uri,
        queryParameters: queryParameters,
        options: Options(headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        }),
      );
      return res.data;
    }
    return _api.get(
      RequestObject(uri: uri, queryParameters: queryParameters),
      protected: true,
    );
  }

  String _dayUri(String userId) {
    switch (staffApi) {
      case YogaActivityStaffApi.trainerToken:
        return URIConstants.trainerMemberYogaData(userId);
      case YogaActivityStaffApi.memberAppStaff:
        return URIConstants.mobileStaffMemberYogaData(userId);
      case YogaActivityStaffApi.none:
        return '${URIConstants.yogadata}/$userId';
    }
  }

  String _datesUri(String userId) {
    switch (staffApi) {
      case YogaActivityStaffApi.trainerToken:
        return URIConstants.trainerMemberYogaDates(userId);
      case YogaActivityStaffApi.memberAppStaff:
        return URIConstants.mobileStaffMemberYogaDates(userId);
      case YogaActivityStaffApi.none:
        return '${URIConstants.yogadata}/$userId/dates';
    }
  }

  Future<List<Map<String, dynamic>>> fetchDay({
    required String userId,
    required String date,
    String tz = 'UTC',
    bool protected = true,
  }) async {
    try {
      final res = await _getJson(
        _dayUri(userId),
        queryParameters: {'date': date, 'tz': tz},
      );
      if (res is Map<String, dynamic>) {
        final meta = res['yoga_metadata'] as Map<String, dynamic>?;
        return List<Map<String, dynamic>>.from(meta?[date] ?? const []);
      }
      return const <Map<String, dynamic>>[];
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const <Map<String, dynamic>>[];
      rethrow;
    }
  }

  Future<List<DateTime>> fetchHighlightDates({
    required String userId,
    String tz = 'UTC',
    DateTime? start,
    DateTime? end,
    String source = 'timestamps',
    String? yogaName,
    bool protected = true,
  }) async {
    final queryParameters = <String, String>{
      'tz': tz,
      'source': source,
      if (start != null) 'start': DateFormat('yyyy-MM-dd').format(start),
      if (end != null) 'end': DateFormat('yyyy-MM-dd').format(end),
      if (yogaName != null) 'yogaName': yogaName,
    };

    try {
      final res = await _getJson(
        _datesUri(userId),
        queryParameters: queryParameters,
      );
      if (res is Map<String, dynamic>) {
        final dates = List<dynamic>.from(res['dates'] ?? const <dynamic>[]);
        return dates.map((d) {
          final dt = DateTime.parse(d.toString());
          return DateTime(dt.year, dt.month, dt.day);
        }).toList();
      }
      return const <DateTime>[];
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const <DateTime>[];
      rethrow;
    }
  }
}
