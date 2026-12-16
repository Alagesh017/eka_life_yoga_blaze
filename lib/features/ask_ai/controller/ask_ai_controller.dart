import 'dart:convert';

import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../home_screen/controller/home_controller.dart';
import '../../home_screen/service/routine_service.dart';
import '../../home_screen/view/helpers/home_screen_utils.dart';
import '../helpers/ask_ai_day_prefs.dart';
import '../service/ask_ai_routine_suggestion_service.dart';

class AskAiController extends GetxController {
  AskAiController({AskAiRoutineSuggestionService? service})
      : _service = service ?? Get.find<AskAiRoutineSuggestionService>();

  final AskAiRoutineSuggestionService _service;

  final RxBool loading = false.obs;
  final RxnString errorMessage = RxnString();
  final RxBool profileComplete = false.obs;
  final RxList<String> missingFields = <String>[].obs;
  final Rxn<Map<String, dynamic>> profile = Rxn();
  final Rxn<Map<String, dynamic>> health = Rxn();
  final RxList<Map<String, dynamic>> suggestions =
      <Map<String, dynamic>>[].obs;
  final RxBool applying = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadSuggestions();
  }

  Future<void> loadSuggestions() async {
    loading.value = true;
    errorMessage.value = null;
    try {
      final data = await _service.fetchSuggestions();
      if (data == null) {
        errorMessage.value = 'Could not load AI analysis. Try again.';
        return;
      }
      profileComplete.value = data['profile_complete'] == true;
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
    } catch (e) {
      errorMessage.value = 'Analysis failed: $e';
    } finally {
      loading.value = false;
    }
  }

  /// Resolves workout days for a suggestion (API list, embedded json, or routine fetch).
  Future<List<int>> resolveTargetDays(Map<String, dynamic> item) async {
    var days = AskAiDayPrefs.fromSuggestion(item);
    if (days.isNotEmpty) return days;

    final id = (item['routine_id'] as num?)?.toInt();
    if (id == null) return days;

    final current = AskAiDayPrefs.readCurrent();
    final json = await _loadRoutineJson(id, item, current);
    item['routine_json'] = json;
    return AskAiDayPrefs.fromRoutineMap(json);
  }

  Future<bool> applySuggestion(
    Map<String, dynamic> item, {
    required bool updatePreferredDays,
  }) async {
    final id = (item['routine_id'] as num?)?.toInt();
    if (id == null) return false;
    final routineName =
        (item['routine_name'] ?? 'Routine').toString();
    final targetDays = AskAiDayPrefs.fromSuggestion(item);

    applying.value = true;
    try {
      final res = await _service.applyRoutine(
        routineId: id,
        updatePreferredDays: updatePreferredDays && targetDays.isNotEmpty,
      );
      if (res == null || res['status'] != 'success') {
        return false;
      }

      final prefs = Globals.sharedPreferences;
      List<int> appliedDays = targetDays;
      final days = res['day_list'];
      if (days is List && days.isNotEmpty) {
        appliedDays = HomeScreenUtils.normalizeIsoWeekdayList(
          HomeScreenUtils.extractIsoWeekdayList(days),
        );
      }

      await prefs.setInt('selected_routine', id);
      await prefs.setInt('selectedRoutineId', id);
      await prefs.setInt('selected_routine_id', id);
      await prefs.setString('selectedRoutineName', routineName);
      await prefs.remove('selectedRoutineLevel');
      await prefs.setBool('force_routine_reload', true);
      await prefs.remove('routine_cleared_in_session');

      var routineJson = await _loadRoutineJson(id, item, appliedDays);
      routineJson['routine_yoga_id'] = id;
      routineJson['id'] = id;
      routineJson['routine_yoga_name'] = routineName;
      routineJson['days_list'] = appliedDays;
      routineJson['daysList'] = appliedDays;
      routineJson['day_preference'] = 'selected';

      await prefs.setString('selectedRoutineJson', jsonEncode(routineJson));

      final userId = prefs.getString('user_id');
      if (Get.isRegistered<RoutineService>()) {
        await Get.find<RoutineService>().mergeSingleRoutineIntoCache(
          routineJson,
          userId: userId,
        );
      }

      if (Get.isRegistered<HomeController>()) {
        final home = Get.find<HomeController>();
        if (appliedDays.isNotEmpty) {
          await home.applySelectedRoutineSnapshot(
            routineId: id,
            routineJson: routineJson,
            dayPrefs: appliedDays,
          );
        }
        await home.refreshOnHomeVisible(force: true);
      } else if (appliedDays.isNotEmpty) {
        await prefs.setString('day_list_json', jsonEncode(appliedDays));
        await prefs.setStringList(
          'day_list',
          appliedDays.map((e) => e.toString()).toList(),
        );
      }

      return true;
    } finally {
      applying.value = false;
    }
  }

  Future<Map<String, dynamic>> _loadRoutineJson(
    int id,
    Map<String, dynamic> item,
    List<int> appliedDays,
  ) async {
    try {
      final userId = Globals.sharedPreferences.getString('user_id') ??
          Globals.sharedPreferences.getString('email');
      final qp = <String, String>{};
      if (userId != null && userId.isNotEmpty) qp['user_id'] = userId;
      qp['include_yoga'] = '1';
      if (appliedDays.isNotEmpty) {
        qp['day_prefs'] = appliedDays.join(',');
      }
      final api = Get.find<APIClient>();
      final res = await api.get(
        RequestObject(
          uri: URIConstants.builtinRoutineById(id),
          queryParameters: qp,
        ),
        protected: false,
      );
      final data = res['data'];
      if (data is List && data.isNotEmpty && data.first is Map) {
        return Map<String, dynamic>.from(data.first as Map);
      }
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
    } catch (_) {}
    return Map<String, dynamic>.from(item);
  }
}