import 'dart:convert';
import '../../../app/core/config/globals.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../widgets/yoga_models.dart';

class YogaCategorySelectionService extends GetxService {
  final APIClient _api;
  final DateFormat _df = DateFormat('yyyy-MM-dd');

  YogaCategorySelectionService(this._api);

  // Cache for yoga poses by category (loaded from single API call)
  final Map<int, List<YogaPose>> _categoryYogasCache = {};

  /// Fetch all categories with their yoga poses
  Future<List<YogaCategory>> fetchCategories({bool protected = false}) async {
    try {
      const req = RequestObject(
        uri: '/yoga_category_main/all_with_yogas',
        connectTimeout: APIClient.catalogConnectTimeout,
        timeout: APIClient.catalogReceiveTimeout,
      );
      final res = await _api.get(req, protected: protected);

      if (res['status'] == 'success' && res['data'] is List) {
        final categories = <YogaCategory>[];
        for (final categoryData in res['data']) {
          final category = YogaCategory.fromJson(categoryData);

          // Store yoga poses for this category
          if (categoryData['yogas'] is List) {
            final yogas = (categoryData['yogas'] as List)
                .map((yogaJson) => YogaPose.fromJson(yogaJson))
                .toList();
            _categoryYogasCache[category.id] = yogas;
          }

          categories.add(category);
        }
        return categories;
      }
      throw Exception('Failed to parse categories');
    } catch (e) {
      throw Exception('Error fetching categories: $e');
    }
  }

  /// Fetch yoga poses by category (from cache)
  Future<List<YogaPose>> fetchYogasByCategory(int categoryId) async {
    return _categoryYogasCache[categoryId] ?? [];
  }

  /// Load saved routine from SharedPreferences
  void loadSavedRoutine({
    required Map<int, DayPlan> plans,
    required List<SelectDaysEntity> daysOrder,
    required bool isEdit,
  }) {
    final raw = Globals.sharedPreferences.getString("data");

    if (raw == null || raw.isEmpty) return;

    dynamic decoded;
    try {
      decoded = json.decode(raw);
    } catch (_) {
      return;
    }

    if (decoded is! Map<String, dynamic>) {
      return;
    }

    final saved = decoded;
    final metadata = saved["yoga_metadata"];

    if (metadata == null || metadata is! Map<String, dynamic>) {
      return;
    }

    // Use smart mapping for edit mode - maps old days to new days based on day ID
    if (isEdit) {
      _mapOldDaysToNewDays(metadata, plans, daysOrder);
    } else {
      // Create mode - direct mapping (old behavior)
      for (final d in daysOrder) {
        final key = "day ${d.id}${d.id}";
        final list = metadata[key];

        if (list == null || list is! List) continue;

        plans[d.id]!.items.clear();

        for (final poseJson in list) {
          if (poseJson is! Map<String, dynamic>) continue;

          final yogaData = poseJson["yoga"];
          final poseId = poseJson["yoga_id"] ?? yogaData?["id"];
          final catId = poseJson["category_id"] ?? yogaData?["category_id"];
          final poseTitle = yogaData?["title"] ?? "";
          final poseImage = yogaData?["imagePath"] ?? "";

          plans[d.id]!.items.add(
                DayPoseItem(
                  pose: YogaPose(
                    id: poseId,
                    title: poseTitle,
                    categoryId: catId,
                    imagePath: poseImage,
                  ),
                  sets: poseJson["sets"],
                  seconds: poseJson["seconds"],
                ),
              );
        }
      }
    }
  }

  /// Smart mapping: if editing, maps old day data to new days
  void _mapOldDaysToNewDays(
    Map<String, dynamic> oldMetadata,
    Map<int, DayPlan> plans,
    List<SelectDaysEntity> daysOrder,
  ) {
    if (oldMetadata.isEmpty) return;

    // Extract old day IDs and their data in order
    final List<int> oldDayIds = [];
    final Map<int, List<DayPoseItem>> oldDayData = {};

    for (final entry in oldMetadata.entries) {
      final match = RegExp(r'day (\d+)').firstMatch(entry.key);
      if (match == null) continue;

      final dayIdStr = match.group(1);
      final doubledDayId = int.tryParse(dayIdStr ?? '');
      if (doubledDayId == null) continue;

      final dayId = doubledDayId ~/ 11;
      final list = entry.value;
      if (list is! List) continue;

      final items = <DayPoseItem>[];
      for (final poseJson in list) {
        if (poseJson is! Map<String, dynamic>) continue;

        final yogaData = poseJson["yoga"];
        final poseId = poseJson["yoga_id"] ?? yogaData?["id"];
        final catId = poseJson["category_id"] ?? yogaData?["category_id"];
        final poseTitle = yogaData?["title"] ?? "";
        final poseImage = yogaData?["imagePath"] ?? "";

        items.add(
          DayPoseItem(
            pose: YogaPose(
              id: poseId,
              title: poseTitle,
              categoryId: catId,
              imagePath: poseImage,
            ),
            sets: poseJson["sets"],
            seconds: poseJson["seconds"],
          ),
        );
      }

      oldDayIds.add(dayId);
      oldDayData[dayId] = items;
    }

    oldDayIds.sort();

    // Step 1: Handle overlapping days (ID-based mapping)
    final Set<int> mappedOldDays = {};
    for (final newDay in daysOrder) {
      if (oldDayData.containsKey(newDay.id)) {
        plans[newDay.id]!.items.clear();
        plans[newDay.id]!.items.addAll(oldDayData[newDay.id]!);
        mappedOldDays.add(newDay.id);
      }
    }

    // Step 2: Handle new days (position-based mapping)
    final unmappedOldDays =
        oldDayIds.where((id) => !mappedOldDays.contains(id)).toList();
    int unmappedIndex = 0;

    for (int i = 0; i < daysOrder.length; i++) {
      final newDay = daysOrder[i];

      if (oldDayData.containsKey(newDay.id)) continue;

      if (unmappedIndex < unmappedOldDays.length) {
        final oldDayId = unmappedOldDays[unmappedIndex];
        plans[newDay.id]!.items.clear();
        plans[newDay.id]!.items.addAll(oldDayData[oldDayId]!);
        unmappedIndex++;
      }
    }
  }

  /// Save days to SharedPreferences
  Future<void> saveDaysToPrefs(List<int> days) async {
    final strings = days.map((e) => e.toString()).toList();
    await Globals.sharedPreferences.setStringList('day_list', strings);
    await Globals.sharedPreferences
        .setString('day_list_json', jsonEncode(days));
  }

  /// Replace day list on server
  Future<bool> replaceDayListOnServer(List<int> days,
      {bool protected = true}) async {
    try {
      final userId = Globals.sharedPreferences.getString('user_id') ?? '';
      if (userId.isEmpty) return false;

      final req = RequestObject(
        uri: '/users/$userId/day-list',
        payload: {'days': days},
      );

      await _api.put(req, protected: protected);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Set selected routine on server
  Future<void> setSelectedRoutineOnServer({
    required String userId,
    required int routineId,
    int? programDays,
    DateTime? startDate,
    DateTime? endDate,
    bool protected = true,
  }) async {
    try {
      final payload = <String, dynamic>{
        'user_id': userId,
        'routine_id': routineId,
      };
      if (programDays != null) payload['program_days'] = programDays;
      if (startDate != null) {
        payload['start_date'] =
            '${startDate.year.toString().padLeft(4, '0')}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
      }
      if (endDate != null) {
        payload['end_date'] =
            '${endDate.year.toString().padLeft(4, '0')}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';
      }
      final req = RequestObject(
        uri: '/users/update-selected-routine',
        payload: payload,
      );

      await _api.post(req, protected: protected);
    } catch (_) {
      // Silently fail as per original implementation
    }
  }

  /// Mark routine selected locally
  Future<void> markRoutineSelectedLocally({
    required int id,
    required String name,
    required Map<String, dynamic> routineJson,
  }) async {
    await Globals.sharedPreferences.setInt('selectedRoutineId', id);
    await Globals.sharedPreferences.setInt('selected_routine', id);
    await Globals.sharedPreferences.setInt('selected_routine_id', id);
    await Globals.sharedPreferences.setString('selectedRoutineName', name);
    await Globals.sharedPreferences
        .setString('selectedRoutineJson', jsonEncode(routineJson));
  }

  /// Save routine (create or update)
  Future<Map<String, dynamic>> saveRoutine({
    required int routineId,
    required String routineName,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
    required int? routineType,
    required String? routineDifficulty,
    required bool isEdit,
    required List<int> selectedIds,
    required Map<String, List<Map<String, dynamic>>> yogaMeta,
    bool protected = true,
  }) async {
    final createdByEmail = Globals.sharedPreferences.getString('email') ??
        Globals.sharedPreferences.getString('user_email') ??
        Globals.sharedPreferences.getString('userEmail');

    if (createdByEmail == null || createdByEmail.isEmpty) {
      throw Exception('User email not found. Please log in again.');
    }

    final basePayload = {
      "routine_yoga_name": routineName,
      "description": description,
      "routine_type": routineType,
      "difficulty_level": routineDifficulty,
      "activity_type": "custom",
      "day_preference": "selected",
      "days_list": selectedIds,
      "yoga_metadata": yogaMeta,
      "start_Date": _df.format(startDate),
      "end_date": _df.format(endDate),
      "status": "active",
      "created_by": createdByEmail,
    };

    final bool isUpdate = isEdit && (routineId > 0);

    try {
      Map<String, dynamic> res;

      if (isUpdate) {
        final req = RequestObject(
          uri: '${URIConstants.yogaRoutines}/$routineId',
          payload: basePayload,
        );
        res = await _api.put(req, protected: protected);
      } else {
        final req = RequestObject(
          uri: URIConstants.yogaRoutines,
          payload: basePayload,
        );
        res = await _api.post(req, protected: protected);
      }

      // Extract saved routine details from response
      final savedJson = Map<String, dynamic>.from(res);

      final int savedId = () {
        final v = savedJson['routine_yoga_id'] ??
            savedJson['id'] ??
            savedJson['routine_id'] ??
            (isUpdate ? routineId : null);
        final int? asInt = v is int ? v : int.tryParse('${v ?? ''}');
        return asInt ?? 0;
      }();

      final String savedName = () {
        final names = [
          savedJson['routine_yoga_name'],
          savedJson['name'],
          savedJson['routine_name'],
          routineName,
        ];
        for (final n in names) {
          if (n is String && n.trim().isNotEmpty) return n;
        }
        return 'Routine';
      }();

      return {
        'savedId': savedId,
        'savedName': savedName,
        'savedJson': savedJson.isNotEmpty ? savedJson : basePayload,
        'isUpdate': isUpdate,
      };
    } catch (e) {
      throw Exception('Error saving routine: $e');
    }
  }
}
