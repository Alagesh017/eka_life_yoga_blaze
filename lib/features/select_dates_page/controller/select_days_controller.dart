// lib/features/select_dates_page/controller/select_days_controller.dart
part of 'select_days_module.dart';

class SelectDaysController extends GetxController with SelectDaysState {
  // APIClient-backed service resolved via DI
  final SelectDaysService service = Get.find<SelectDaysService>();

  // Canonical keys
  static const String _kDayList = 'day_list';            // List<String>
  static const String _kDayListJson = 'day_list_json';   // JSON string mirror

  // Legacy keys (kept only for cleanup)
  static const String _kDaysIdsLegacy = 'days_ids';
  static const String _kSelectedDaysLegacy = 'selected_days_ids';

  @override
  void onInit() {
    super.onInit();
    _restoreSelectedDaysFromPrefs();
    fetchDays();
  }

  /// Re-read prefs when returning via Back (fenix keeps controller alive).
  void refreshFromPrefs() => _restoreSelectedDaysFromPrefs();

  void _restoreSelectedDaysFromPrefs() {
    final raw = Globals.sharedPreferences.getStringList(_kDayList);
    if (raw == null || raw.isEmpty) return;
    final ids = raw
        .map(int.tryParse)
        .whereType<int>()
        .where((id) => id >= 1 && id <= 7)
        .toList();
    if (ids.isNotEmpty) {
      selectedDayIds.assignAll(ids);
    }
  }

  // Fetch days
  Future<void> fetchDays() async {
    isFetching.value = true;
    errorMessage.value = '';
    try {
      final result = await service.fetchDays();
      daysList.assignAll(result);
    } catch (_) {
      errorMessage.value = 'Failed to fetch days';
    } finally {
      isFetching.value = false;
    }
  }

  // Toggle and persist immediately
  Future<void> toggleDaySelection(int dayId) async {
    if (selectedDayIds.contains(dayId)) {
      selectedDayIds.remove(dayId);
    } else {
      selectedDayIds.add(dayId);
    }
    await _saveSelectedDaysToPrefs();
  }

  // Replace selection and persist
  Future<void> setSelectedDays(List<int> ids) async {
    final normalized = _normalizeDays(ids);
    selectedDayIds.assignAll(normalized);
    await _saveSelectedDaysToPrefs();
  }

  // Optional external persist call
  Future<void> persistSelectedDays() => _saveSelectedDaysToPrefs();

  // Quick-pick helpers (boolean getters + apply methods)
  List<int> _allDays() => List<int>.generate(7, (i) => i + 1);
  List<int> _weekdays() => const [1, 2, 3, 4, 5];
  List<int> _weekend() => const [6, 7];

  bool get isAllSelected {
    final s = selectedDayIds.toSet();
    return s.length == 7 && s.containsAll(_allDays());
  }

  bool get isWeekdaysSelected {
    final s = selectedDayIds.toSet();
    return s.length == 5 && s.containsAll(_weekdays());
  }

  bool get isWeekendSelected {
    final s = selectedDayIds.toSet();
    return s.length == 2 && s.containsAll(_weekend());
  }

  Future<void> applyAll() => setSelectedDays(_allDays());
  Future<void> applyWeekdays() => setSelectedDays(_weekdays());
  Future<void> applyWeekend() => setSelectedDays(_weekend());
  Future<void> clearAll() async {
    selectedDayIds.clear();
    await _saveSelectedDaysToPrefs();
  }

  // Clear selection everywhere: UI + persistence
  Future<void> clearDaysSelectionEverywhere() async {
    // Clear reactive UI
    selectedDayIds.clear();

    // Remove canonical stores
    await Globals.sharedPreferences.remove(_kDayList);
    await Globals.sharedPreferences.remove(_kDayListJson);

    // Remove legacy entries for cleanliness
    await Globals.sharedPreferences.remove(_kDaysIdsLegacy);
    await Globals.sharedPreferences.remove(_kSelectedDaysLegacy);
  }

  // ---------- Persistence helpers ----------
  List<int> _normalizeDays(Iterable<int> ids) {
    final list = ids.where((e) => e >= 1 && e <= 7).toSet().toList()..sort();
    return list;
  }

  Future<void> _saveSelectedDaysToPrefs() async {
    final normalized = _normalizeDays(selectedDayIds);
    final asStrings = normalized.map((e) => e.toString()).toList();

    await Globals.sharedPreferences.setStringList(_kDayList, asStrings);
    await Globals.sharedPreferences.setString(_kDayListJson, jsonEncode(normalized));

    // Keep in-memory normalized
    selectedDayIds.assignAll(normalized);
  }
}
