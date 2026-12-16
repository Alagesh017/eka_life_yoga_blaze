import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../styles/themes/app_colors.dart';
import '../../home_screen/model/meditation_model.dart';
import '../../home_screen/service/meditation_service.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../home_screen/view/helpers/meditation_duration_format.dart';

class MeditationTrackingController extends GetxController {
  final Rxn<MeditationDayData> selectedDayData = Rxn<MeditationDayData>();
  final RxMap<String, dynamic> summaryStats = <String, dynamic>{}.obs;
  final RxBool isLoading = true.obs;
  final Rx<DateTime> selectedDay = DateTime.now().obs;

  bool get isSelectedToday {
    final now = DateTime.now();
    final d = selectedDay.value;
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  static DateTime _dateOnly(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  static DateTime _weekStartMonday(DateTime day) {
    final d = _dateOnly(day);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  @override
  void onInit() {
    super.onInit();
    selectedDay.value = _dateOnly(DateTime.now());
    loadData();
  }

  Map<String, MeditationDayData> _groupSessionsByDate(
    List<MeditationSession> sessions,
  ) {
    final byDate = <String, List<MeditationSession>>{};
    for (final session in sessions) {
      if (session.durationSeconds <= 0) continue;
      final key = MeditationService.normalizeDateKey(session.dateKey);
      byDate.putIfAbsent(key, () => []).add(session);
    }

    final grouped = <String, MeditationDayData>{};
    for (final entry in byDate.entries) {
      final list = entry.value
        ..sort((a, b) => b.startTime.compareTo(a.startTime));
      final totalSec =
          list.fold<int>(0, (sum, s) => sum + s.durationSeconds);
      grouped[entry.key] = MeditationDayData(
        date: entry.key,
        sessions: list,
        totalDurationSeconds: totalSec,
        totalSessions: list.length,
      );
    }
    return grouped;
  }

  void _mergeWeeklyFallback(
    Map<String, MeditationDayData> grouped,
    MeditationWeeklyStats ws,
  ) {
    for (final day in ws.dailyData) {
      if (grouped.containsKey(day.date)) continue;
      if (day.totalDurationSeconds <= 0 && day.sessions.isEmpty) continue;
      grouped[day.date] = day;
    }
  }

  void _applySelectedDay(Map<String, MeditationDayData> grouped) {
    final key = MeditationService.normalizeDateKey(selectedDay.value);
    selectedDayData.value = grouped[key];

    final day = selectedDayData.value;
    final totalSessions = day?.totalSessions ?? 0;
    final totalDurationSeconds = day?.totalDurationSeconds ?? 0;
    String averageLabel = '—';
    if (totalSessions > 0 && totalDurationSeconds > 0) {
      averageLabel = MeditationDurationFormat.display(
        totalDurationSeconds ~/ totalSessions,
      );
    }

    summaryStats.assignAll({
      'totalSessions': totalSessions,
      'totalDurationSeconds': totalDurationSeconds,
      'averageDurationLabel': averageLabel,
    });
  }

  Future<void> loadData([BuildContext? context]) async {
    isLoading.value = true;
    try {
      final weekStart = _weekStartMonday(selectedDay.value);
      final review = await MeditationService.getActivityReview(
        weekStart: weekStart,
      );

      Map<String, MeditationDayData> grouped;

      if (review != null) {
        grouped = _groupSessionsByDate(review.sessions);
        _mergeWeeklyFallback(grouped, review.weekly);
      } else {
        final ws = await MeditationService.getWeeklyStats(weekStart: weekStart);
        grouped = {};
        _mergeWeeklyFallback(grouped, ws);
        final rangeEnd = DateTime(
          ws.weekEnd.year,
          ws.weekEnd.month,
          ws.weekEnd.day,
        );
        final fallbackSessions = await MeditationService.getSessionsForDateRange(
          weekStart,
          rangeEnd,
        );
        if (fallbackSessions.isNotEmpty) {
          grouped = _groupSessionsByDate(fallbackSessions);
          _mergeWeeklyFallback(grouped, ws);
        }
      }

      _applySelectedDay(grouped);
      isLoading.value = false;
    } catch (e) {
      isLoading.value = false;
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  Future<void> pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDay.value,
      firstDate: DateTime(2022),
      lastDate: DateTime.now(),
      builder: (context, child) {
        final isDark = HomeScreenTheme.isDark(context);
        final primary = isDark ? AppColors.teal400 : AppColors.tealStart;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: (isDark ? ColorScheme.dark : ColorScheme.light)(
              primary: primary,
              onPrimary: AppColors.white,
              surface: HomeScreenTheme.cardSurface(context),
              onSurface: HomeScreenTheme.headingText(context),
            ),
            textTheme: Theme.of(context).textTheme.apply(
                  bodyColor: HomeScreenTheme.bodyText(context),
                  displayColor: HomeScreenTheme.headingText(context),
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      selectedDay.value = _dateOnly(picked);
      await loadData(context);
    }
  }

  Future<void> setToToday(BuildContext context) async {
    selectedDay.value = _dateOnly(DateTime.now());
    await loadData(context);
  }
}