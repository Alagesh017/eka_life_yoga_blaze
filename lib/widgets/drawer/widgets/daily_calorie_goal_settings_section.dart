import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../features/home_screen/controller/daily_calorie_goal_controller.dart';
import '../../../styles/themes/app_colors.dart';

/// Drawer settings: daily calorie goal slider + Ask AI.
class DailyCalorieGoalSettingsSection extends StatelessWidget {
  const DailyCalorieGoalSettingsSection({
    super.key,
    required this.settingsTextColor,
  });

  final Color settingsTextColor;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<DailyCalorieGoalController>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily calorie goal',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: settingsTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Target for calories burned (yoga + steps) on home progress',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: settingsTextColor.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 12),
          Obx(() {
            final goal = ctrl.dailyGoalKcal.value.toDouble();
            return Column(
              children: [
                Text(
                  '${ctrl.dailyGoalKcal.value} kcal',
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.tealStart,
                  ),
                ),
                SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 6,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 10),
                    activeTrackColor: AppColors.tealStart,
                    inactiveTrackColor: AppColors.grey300,
                    thumbColor: AppColors.tealStart,
                  ),
                  child: Slider(
                    value: goal,
                    min: DailyCalorieGoalController.minGoalKcal.toDouble(),
                    max: DailyCalorieGoalController.maxGoalKcal.toDouble(),
                    divisions: DailyCalorieGoalController.maxGoalKcal -
                        DailyCalorieGoalController.minGoalKcal,
                    label: '${ctrl.dailyGoalKcal.value}',
                    onChanged: (v) => ctrl.setGoalKcal(v.round()),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${DailyCalorieGoalController.minGoalKcal}',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: settingsTextColor.withValues(alpha: 0.7),
                      ),
                    ),
                    Text(
                      '${DailyCalorieGoalController.maxGoalKcal}',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: settingsTextColor.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
          const SizedBox(height: 12),
          Obx(() {
            final loading = ctrl.isFetchingAiSuggestion.value;
            return _AskAiButton(
              loading: loading,
              textColor: settingsTextColor,
              onPressed: loading
                  ? null
                  : () => ctrl.suggestGoalFromAverage(context: context),
            );
          }),
        ],
      ),
    );
  }
}

class _AskAiButton extends StatelessWidget {
  const _AskAiButton({
    required this.loading,
    required this.textColor,
    required this.onPressed,
  });

  final bool loading;
  final Color textColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.surface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(50),
        child: Ink(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            gradient: AppColors.ctaBorderGradient,
          ),
          child: Container(
            margin: const EdgeInsets.all(2),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(48),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.tealStart,
                    ),
                  )
                else
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.tealStart,
                    size: 20,
                  ),
                const SizedBox(width: 8),
                Text(
                  loading ? 'Analyzing…' : 'Ask AI',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
