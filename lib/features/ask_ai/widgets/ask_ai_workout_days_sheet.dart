import 'package:flutter/material.dart';

import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../core/theme/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../home_screen/widgets/routine/routine_select_header_widgets.dart';
import '../helpers/ask_ai_day_prefs.dart';

/// Weekday picker (same UI as routine calendar) with a fixed day count from the suggestion.
abstract final class AskAiWorkoutDaysSheet {
  AskAiWorkoutDaysSheet._();

  static List<DayOption> _defaultDayOptions() {
    const labels = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return List.generate(
      7,
      (i) => DayOption(id: i + 1, name: labels[i]),
    );
  }

  static Set<int> _initialSelection({
    required int requiredCount,
    required List<int> suggestedDays,
  }) {
    if (requiredCount <= 0) return {};
    final sorted = [...suggestedDays]..sort();
    if (sorted.length >= requiredCount) {
      return sorted.take(requiredCount).toSet();
    }
    // Fallback: first N weekdays (Mon..) when routine days are not in payload.
    final picks = <int>[];
    for (var id = 1; id <= 7 && picks.length < requiredCount; id++) {
      picks.add(id);
    }
    return picks.toSet();
  }

  /// Returns sorted ISO weekday ids (1=Mon … 7=Sun), or null if cancelled.
  static Future<List<int>?> show({
    required BuildContext context,
    required int requiredCount,
    required List<int> suggestedDays,
    String? routineName,
  }) async {
    if (requiredCount <= 0) return suggestedDays;

    final initial = _initialSelection(
      requiredCount: requiredCount,
      suggestedDays: suggestedDays,
    );

    final title = routineName != null && routineName.isNotEmpty
        ? 'Your workout days'
        : 'Choose workout days';
    final subtitle =
        'This routine is ${AskAiDayPrefs.dayCountLabel(requiredCount)} per week. '
        'Tap the days you will practise yoga.';

    final result = await showAppModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HomeScreenTheme.routinePickerSurface(context),
      builder: (ctx) => BottomSheetSafeBody(
        child: EditDaysSheetLite(
          days: _defaultDayOptions(),
          initialSelected: initial,
          headerColor: AppColors.tealCyan,
          exactSelectionCount: requiredCount,
          headerTitle: title,
          headerSubtitle: subtitle,
          saveLabel: 'Continue',
        ),
      ),
    );

    if (result == null) return null;
    final sorted = result.where((e) => e >= 1 && e <= 7).toSet().toList()
      ..sort();
    if (sorted.length != requiredCount) return null;
    return sorted;
  }
}