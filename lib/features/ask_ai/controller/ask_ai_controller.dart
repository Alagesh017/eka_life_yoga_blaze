import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/shell/home_shell_controller.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../home_screen/controller/home_controller.dart';
import '../../home_screen/service/routine_expiry_service.dart';
import '../../home_screen/model/yoga_pose.dart';
import '../../home_screen/model/yoga_routine.dart';
import '../../home_screen/service/routine_service.dart';
import '../../home_screen/service/user_service.dart';
import '../../home_screen/service/yoga_service.dart';
import '../../home_screen/view/helpers/home_screen_utils.dart';
import '../../home_screen/widgets/routine/routine_program_duration_dialog.dart';
import '../helpers/ask_ai_day_prefs.dart';
import '../helpers/ask_ai_suggestion_mapper.dart';
import '../service/ask_ai_routine_suggestion_service.dart';

class AskAiController extends GetxController {
  AskAiController({AskAiRoutineSuggestionService? service})
      : _service = service ?? Get.find<AskAiRoutineSuggestionService>();

  final AskAiRoutineSuggestionService _service;

  final RxBool loading = false.obs;
  final RxBool profileComplete = false.obs;
  final RxnString profileIncompleteMessage = RxnString();
  final RxList<String> missingFields = <String>[].obs;
  final Rxn<Map<String, dynamic>> profile = Rxn();
  final Rxn<Map<String, dynamic>> health = Rxn();
  final RxList<Map<String, dynamic>> suggestions =
      <Map<String, dynamic>>[].obs;
  final RxBool applying = false.obs;
  final Rxn<int> applyingRoutineId = Rxn<int>();
  final RxMap<int, List<int>> resolvedDaysCache = <int, List<int>>{}.obs;
  final RxMap<int, Map<String, dynamic>> routineJsonCache =
      <int, Map<String, dynamic>>{}.obs;
  final RxMap<int, YogaPose> yogaPoseById = <int, YogaPose>{}.obs;

  List<int> daysForSuggestion(Map<String, dynamic> item) {
    final id = (item['routine_id'] as num?)?.toInt();
    if (id != null) {
      final cached = resolvedDaysCache[id];
      if (cached != null && cached.isNotEmpty) return cached;
    }
    return AskAiDayPrefs.fromSuggestion(item);
  }

  @override
  void onInit() {
    super.onInit();
    loadSuggestions();
  }

  Future<void> loadSuggestions() async {
    loading.value = true;
    try {
      final data = await _service.fetchSuggestions();
      if (data == null) {
        debugPrint('AskAiController.loadSuggestions: empty response');
        return;
      }
      profileComplete.value = data['profile_complete'] == true;
      if (profileComplete.value) {
        profileIncompleteMessage.value = null;
      } else {
        final msg = data['message']?.toString();
        profileIncompleteMessage.value = (msg != null && msg.trim().isNotEmpty)
            ? msg.trim()
            : 'Complete your profile to unlock personalised health analysis and routine suggestions.';
        suggestions.clear();
        health.value = null;
      }
      missingFields.assignAll(
        (data['missing_fields'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
      final prof = data['profile'];
      if (prof is Map) {
        profile.value = Map<String, dynamic>.from(prof);
      }
      final h = data['health'];
      if (h is Map) {
        health.value = Map<String, dynamic>.from(h);
      }
      final list = data['suggestions'];
      if (list is List) {
        suggestions.assignAll(
          list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList(),
        );
      } else {
        suggestions.clear();
      }
      unawaited(_prefetchSuggestionMeta());
    } catch (e, st) {
      debugPrint('AskAiController.loadSuggestions failed: $e');
      debugPrint('$st');
    } finally {
      loading.value = false;
    }
  }

  void _ingestPoseRows(List<Map<String, dynamic>> rows) {
    for (final row in rows) {
      final pose = YogaPose.fromJson(row);
      if (pose.id > 0) yogaPoseById[pose.id] = pose;
    }
    if (yogaPoseById.isNotEmpty) yogaPoseById.refresh();
  }

  Future<void> _ensurePoseMap({bool awaitNetwork = false}) async {
    if (yogaPoseById.isNotEmpty && !awaitNetwork) return;
    if (!Get.isRegistered<YogaService>()) return;
    final yoga = Get.find<YogaService>();
    _ingestPoseRows(yoga.getCachedYogaMainSync());
    if (yogaPoseById.isNotEmpty && !awaitNetwork) return;
    try {
      final list = await yoga.getYogaMainCached(
        protected: true,
        awaitRefresh: awaitNetwork,
      );
      _ingestPoseRows(list);
    } catch (_) {}
  }

  Future<Map<int, YogaPose>> poseMapForPreview() async {
    await _ensurePoseMap();
    if (yogaPoseById.isEmpty) {
      await _ensurePoseMap(awaitNetwork: true);
    }
    return Map<int, YogaPose>.from(yogaPoseById);
  }

  YogaRoutine? yogaRoutineForSuggestionSync(Map<String, dynamic> item) {
    final id = (item['routine_id'] as num?)?.toInt();
    if (id == null) return null;
    Map<String, dynamic>? json = routineJsonCache[id];
    if (json == null && item['routine_json'] is Map) {
      json = Map<String, dynamic>.from(item['routine_json'] as Map);
    }
    if (!AskAiSuggestionMapper.hasDisplayableMetadata(json)) return null;
    return AskAiSuggestionMapper.toYogaRoutine(item, routineJson: json);
  }

  /// Full routine row (all day slots) for premium card + preview.
  Future<YogaRoutine?> ensureSuggestionRoutine(Map<String, dynamic> item) async {
    final cached = yogaRoutineForSuggestionSync(item);
    if (cached != null) return cached;

    final id = (item['routine_id'] as num?)?.toInt();
    if (id == null) return null;
    try {
      final json = await _loadRoutineJson(id, item, const []);
      routineJsonCache[id] = json;
      item['routine_json'] = HomeScreenUtils.deepCloneJsonMap(json);
      routineJsonCache.refresh();
    } catch (_) {}
    return yogaRoutineForSuggestionSync(item);
  }

  Future<void> _prefetchSuggestionMeta() async {
    await _ensurePoseMap();
    final snapshot = suggestions.toList();
    for (final item in snapshot) {
      final id = (item['routine_id'] as num?)?.toInt();
      if (id == null) continue;
      try {
        final days = await resolveTargetDays(item);
        resolvedDaysCache[id] = days;
      } catch (_) {
        resolvedDaysCache[id] = AskAiDayPrefs.fromSuggestion(item);
      }
      try {
        if (routineJsonCache[id] == null) {
          final json = await _loadRoutineJson(id, item, const []);
          routineJsonCache[id] = json;
          item['routine_json'] = HomeScreenUtils.deepCloneJsonMap(json);
        }
      } catch (_) {}
    }
    resolvedDaysCache.refresh();
    routineJsonCache.refresh();
  }

  /// Resolves workout days for a suggestion (API list, embedded json, or routine fetch).
  Future<List<int>> resolveTargetDays(Map<String, dynamic> item) async {
    var days = AskAiDayPrefs.fromSuggestion(item);
    if (days.isNotEmpty) return days;

    final id = (item['routine_id'] as num?)?.toInt();
    if (id == null) return days;

    // Do not pass the user's stored prefs — load the routine's canonical days.
    final json = await _loadRoutineJson(id, item, const []);
    item['routine_json'] = HomeScreenUtils.deepCloneJsonMap(json);
    return AskAiDayPrefs.fromRoutineMap(json);
  }

  /// Ensures [seed] contains the routine's weekday list (from suggestion or API).
  Future<List<int>> ensureRoutineWorkoutDays(
    Map<String, dynamic> item, [
    List<int> seed = const [],
  ]) async {
    var days = seed.isNotEmpty
        ? HomeScreenUtils.normalizeIsoWeekdayList(seed)
        : AskAiDayPrefs.fromSuggestion(item);
    final need = AskAiDayPrefs.routineDayCount(item, days);
    if (days.length == need && need > 0) return days;
    if (days.isNotEmpty && need <= 0) return days;

    days = await resolveTargetDays(item);
    if (days.isNotEmpty) return days;

    final id = (item['routine_id'] as num?)?.toInt();
    if (id == null) return days;
    final json = await _loadRoutineJson(id, item, const []);
    return AskAiDayPrefs.fromRoutineMap(json);
  }

  Future<bool> applySuggestion(
    Map<String, dynamic> item, {
    required bool updatePreferredDays,
    required int programDays,
    List<int> workoutDays = const [],
  }) async {
    final id = (item['routine_id'] as num?)?.toInt();
    if (id == null) return false;
    final routineName =
        (item['routine_name'] ?? 'Routine').toString();
    final targetDays = workoutDays.isNotEmpty
        ? HomeScreenUtils.normalizeIsoWeekdayList(workoutDays)
        : AskAiDayPrefs.fromSuggestion(item);

    applying.value = true;
    applyingRoutineId.value = id;
    try {
      final syncDays = updatePreferredDays && targetDays.isNotEmpty;
      final res = await _service.applyRoutine(
        routineId: id,
        updatePreferredDays: syncDays,
        dayList: syncDays ? targetDays : null,
      );
      if (res == null || res['status'] != 'success') {
        debugPrint(
          'AskAiController.applySuggestion failed: ${res?['error'] ?? res}',
        );
        return false;
      }

      final prefs = Globals.sharedPreferences;
      // Prefer the days the user picked (Mon=1 … Sun=7); API echoes after save.
      var appliedDays =
          HomeScreenUtils.normalizeIsoWeekdayList(targetDays);
      if (syncDays) {
        final days = res['day_list'];
        if (days is List && days.isNotEmpty) {
          final fromApi = HomeScreenUtils.normalizeIsoWeekdayList(
            HomeScreenUtils.extractIsoWeekdayList(days),
          );
          if (fromApi.length == appliedDays.length) {
            appliedDays = fromApi;
          }
        }
      }

      await prefs.setInt('selected_routine', id);
      await prefs.setInt('selectedRoutineId', id);
      await prefs.setInt('selected_routine_id', id);
      await prefs.setString('selectedRoutineName', routineName);
      await prefs.remove('selectedRoutineLevel');
      await prefs.setBool('force_routine_reload', true);
      await prefs.remove('routine_cleared_in_session');

      final userEmail = prefs.getString('email') ?? prefs.getString('user_id');
      final dateMap = routineProgramDatesFromDays(programDays);
      final startDate = DateTime.tryParse(dateMap['start_date'] ?? '');
      final endDate = DateTime.tryParse(dateMap['end_date'] ?? '');
      if (userEmail != null && userEmail.isNotEmpty) {
        final saved = await UserService().updateSelectedRoutine(
          userId: userEmail,
          routineId: id,
          programDays: programDays,
          startDate: startDate,
          endDate: endDate,
        );
        if (!saved) return false;
        if (syncDays && appliedDays.isNotEmpty) {
          await UserService.updateDayList(
            userEmail,
            appliedDays,
            preserveSelectedRoutine: true,
          );
        }
      }

      var routineJson = HomeScreenUtils.deepCloneJsonMap(
        await _loadRoutineJson(id, item, appliedDays),
      );
      routineJson['routine_yoga_id'] = id;
      routineJson['id'] = id;
      routineJson['routine_yoga_name'] = routineName;
      routineJson['days_list'] = appliedDays;
      routineJson['daysList'] = appliedDays;
      routineJson['day_preference'] = 'selected';
      routineJson.addAll(dateMap);
      routineJson['startDate'] = dateMap['start_date'];
      routineJson['endDate'] = dateMap['end_date'];
      routineJson['program_days'] = programDays;

      await prefs.setString('selectedRoutineJson', jsonEncode(routineJson));
      await RoutineExpiryService.clearDismissal();

      final userId = prefs.getString('user_id');
      if (Get.isRegistered<RoutineService>()) {
        await Get.find<RoutineService>().mergeSingleRoutineIntoCache(
          routineJson,
          userId: userId,
        );
      }

      item['days_list'] = appliedDays;
      item['daysList'] = appliedDays;

      if (Get.isRegistered<HomeController>()) {
        final home = Get.find<HomeController>();
        home.state.selectedRoutineId.value = id;
        home.state.selectedRoutineName.value = routineName;
        if (appliedDays.isNotEmpty) {
          await home.applySelectedRoutineSnapshot(
            routineId: id,
            routineJson: routineJson,
            dayPrefs: appliedDays,
          );
          await home.refreshUserDayPrefs();
        }
        final uid = prefs.getString('user_id') ?? prefs.getString('email');
        if (uid != null && uid.isNotEmpty) {
          await home.fetchRoutinesForUser(uid, awaitRefresh: true);
        } else {
          await home.fetchRoutines(awaitRefresh: true);
        }
        await home.refreshOnHomeVisible(force: true);
        if (Get.isRegistered<HomeShellController>()) {
          Get.find<HomeShellController>().reloadYogaTab();
        }
      } else if (appliedDays.isNotEmpty) {
        await prefs.setString('day_list_json', jsonEncode(appliedDays));
        await prefs.setStringList(
          'day_list',
          appliedDays.map((e) => e.toString()).toList(),
        );
      }

      if (appliedDays.isNotEmpty) {
        resolvedDaysCache[id] = appliedDays;
        resolvedDaysCache.refresh();
      }

      return true;
    } finally {
      applying.value = false;
      applyingRoutineId.value = null;
    }
  }

  int? _routineIdFromRow(Map<String, dynamic> row) {
    final raw = row['routine_yoga_id'] ?? row['id'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw');
  }

  Future<Map<String, dynamic>> _loadRoutineJson(
    int id,
    Map<String, dynamic> item,
    List<int> appliedDays,
  ) async {
    final userId = Globals.sharedPreferences.getString('user_id') ??
        Globals.sharedPreferences.getString('email');

    try {
      if (Get.isRegistered<RoutineService>()) {
        for (final row in Get.find<RoutineService>()
            .getCachedBasicRoutinesSync(userId: userId)) {
          if (_routineIdFromRow(row) == id &&
              AskAiSuggestionMapper.hasDisplayableMetadata(row)) {
            return _mergeRoutinePayload(row, item);
          }
        }
      }

      if (Get.isRegistered<RoutineService>()) {
        final row = await Get.find<RoutineService>().getSingleRoutine(
          id,
          userId: userId,
          protected: true,
          dayPrefs: appliedDays,
          dayOnly: false,
        );
        if (row != null && row.isNotEmpty) {
          return _mergeRoutinePayload(row, item);
        }
      }

      final qp = <String, String>{
        'include_yoga': '1',
        'tz': TimezoneUtils.deviceTz(),
      };
      if (userId != null && userId.isNotEmpty) qp['user_id'] = userId;
      if (appliedDays.isNotEmpty) {
        qp['day_prefs'] = appliedDays.join(',');
      }
      final api = Get.find<APIClient>();
      final res = await api.get(
        RequestObject(
          uri: URIConstants.builtinRoutineById(id),
          queryParameters: qp,
        ),
        protected: true,
      );
      final data = res['data'];
      if (data is List && data.isNotEmpty && data.first is Map) {
        return _mergeRoutinePayload(
          Map<String, dynamic>.from(data.first as Map),
          item,
        );
      }
      if (data is Map) {
        return _mergeRoutinePayload(Map<String, dynamic>.from(data), item);
      }
    } catch (_) {}

    return _mergeRoutinePayload(
      Map<String, dynamic>.from(item),
      item,
    );
  }

  Map<String, dynamic> _mergeRoutinePayload(
    Map<String, dynamic> base,
    Map<String, dynamic> suggestion,
  ) {
    final out = HomeScreenUtils.deepCloneJsonMap(base);
    final embedded = suggestion['routine_json'];
    if (embedded is Map) {
      final nested = Map<String, dynamic>.from(embedded);
      for (final entry in nested.entries) {
        final v = entry.value;
        if (v == null) continue;
        if (!out.containsKey(entry.key) ||
            out[entry.key] == null ||
            (out[entry.key] is Map && (out[entry.key] as Map).isEmpty) ||
            (out[entry.key] is List && (out[entry.key] as List).isEmpty)) {
          out[entry.key] = v;
        }
      }
    }
    if ((out['yoga_metadata'] == null ||
            (out['yoga_metadata'] is Map &&
                (out['yoga_metadata'] as Map).isEmpty)) &&
        suggestion['days_list'] != null) {
      out['days_list'] ??= suggestion['days_list'];
      out['daysList'] ??= suggestion['days_list'];
    }
    return out;
  }
}