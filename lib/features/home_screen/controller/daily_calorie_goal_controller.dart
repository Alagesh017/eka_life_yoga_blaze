import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../service/home_service.dart';

/// User target for daily calories burned (yoga + steps), shown on home rings.
class DailyCalorieGoalController extends GetxController {
  DailyCalorieGoalController({HomeService? homeService})
      : _homeService = homeService ?? Get.find<HomeService>();

  static const String prefsKey = 'daily_calorie_goal_kcal';
  static const int defaultGoalKcal = 400;
  static const int minGoalKcal = 50;
  static const int maxGoalKcal = 1000;

  final HomeService _homeService;

  final RxInt dailyGoalKcal = defaultGoalKcal.obs;
  final RxBool isFetchingAiSuggestion = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadFromPrefs();
  }

  void _loadFromPrefs() {
    final stored = Globals.sharedPreferences.getInt(prefsKey);
    dailyGoalKcal.value = _clampGoal(stored ?? defaultGoalKcal);
  }

  int _clampGoal(int value) =>
      value.clamp(minGoalKcal, maxGoalKcal).toInt();

  Future<void> setGoalKcal(int value) async {
    final clamped = _clampGoal(value);
    dailyGoalKcal.value = clamped;
    await Globals.sharedPreferences.setInt(prefsKey, clamped);
  }

  /// Uses backend average of historical daily burn (yoga + steps).
  Future<void> suggestGoalFromAverage({
    required BuildContext context,
    String tz = 'UTC',
  }) async {
    if (isFetchingAiSuggestion.value) return;
    isFetchingAiSuggestion.value = true;
    try {
      final result = await _homeService.getAverageDailyCalories(tz: tz);
      if (!context.mounted) return;
      if (result == null) {
        _showSnack(context, 'Could not load your calorie average. Try again.');
        return;
      }

      final days = (result['days_count'] as num?)?.toInt() ?? 0;
      if (days <= 0) {
        _showSnack(
          context,
          'No activity history yet. Complete yoga or steps first.',
        );
        return;
      }

      final suggested = (result['suggested_goal'] as num?)?.toInt() ??
          (result['average_daily_calories'] as num?)?.round() ??
          defaultGoalKcal;
      await setGoalKcal(suggested);
      if (!context.mounted) return;
      _showSnack(
        context,
        'Goal set to ${dailyGoalKcal.value} kcal (avg over $days days)',
      );
    } catch (e) {
      if (!context.mounted) return;
      _showSnack(context, 'Ask AI failed: $e');
    } finally {
      isFetchingAiSuggestion.value = false;
    }
  }

  void _showSnack(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
