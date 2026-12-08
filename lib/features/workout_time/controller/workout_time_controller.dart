import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';

class WorkoutTimeController extends GetxController {
  static const _kStart = 'workout_start_time';
  static const _kEnd = 'workout_end_time';
  static const _kPreferred = 'preferred_workout_time';

  final startTime = Rx<String?>(null);
  final endTime = Rx<String?>(null);

  /// Legacy alias for profile update screen (single start time).
  Rx<String?> get selectedTime => startTime;
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    startTime.value =
        Globals.sharedPreferences.getString(_kStart) ?? '06:00 AM';
    endTime.value = Globals.sharedPreferences.getString(_kEnd) ?? '07:00 AM';
    final legacy = Globals.sharedPreferences.getString(_kPreferred);
    if (legacy != null && legacy.contains(' - ')) {
      final parts = legacy.split(' - ');
      if (parts.length == 2) {
        startTime.value = parts[0].trim();
        endTime.value = parts[1].trim();
      }
    }
  }

  void selectStart(String time) => startTime.value = time;

  void selectEnd(String time) => endTime.value = time;

  void reloadFromPrefs() {
    startTime.value =
        Globals.sharedPreferences.getString(_kStart) ?? '06:00 AM';
    endTime.value = Globals.sharedPreferences.getString(_kEnd) ?? '07:00 AM';
    final legacy = Globals.sharedPreferences.getString(_kPreferred);
    if (legacy != null && legacy.contains(' - ')) {
      final parts = legacy.split(' - ');
      if (parts.length == 2) {
        startTime.value = parts[0].trim();
        endTime.value = parts[1].trim();
      }
    }
  }

  bool get isValid =>
      startTime.value != null &&
      endTime.value != null &&
      startTime.value!.isNotEmpty &&
      endTime.value!.isNotEmpty;

  /// Persists start–end window for BMR registration payload.
  Future<void> persistLocally() async {
    final start = startTime.value;
    final end = endTime.value;
    if (start == null || end == null) return;
    await Globals.sharedPreferences.setString(_kStart, start);
    await Globals.sharedPreferences.setString(_kEnd, end);
    await Globals.sharedPreferences.setString(_kPreferred, '$start - $end');
  }

  void select(String time) => selectStart(time);
}