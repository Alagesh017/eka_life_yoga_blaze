// lib/features/select_dates_page/view/select_page_view.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../widgets/feedback/eka_toast.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/buttons/profile_flow_dual_nav.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../../../widgets/safe_area/profile_flow_body.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../profile_completion/profile_completion_progress.dart';
import '../../workout_time/controller/workout_time_controller.dart';
import '../widgets/workout_time_range_section.dart';
import '../controller/select_days_module.dart';
import '../widgets/quick_pick_bar.dart';
import '../widgets/days_grid.dart';
import '../widgets/selection_summary_card.dart';
import '../modal/select_days_entity.dart';

enum QuickPick { all, weekdays, weekend }

class SelectPageView extends GetView<SelectDaysController> {
  final double heightValue;
  final double weightValue;
  final int selectedGender;

  const SelectPageView({
    super.key,
    required this.heightValue,
    required this.weightValue,
    required this.selectedGender,
  });

  @override
  Widget build(BuildContext context) {
    controller.refreshFromPrefs();
    if (Get.isRegistered<WorkoutTimeController>()) {
      Get.find<WorkoutTimeController>().reloadFromPrefs();
    }
    final mq = MediaQuery.of(context);
    final double w = mq.size.width;
    final double s = _scale(w);
    final double hPad = 18 * s;
    final double vGap = 14 * s;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;

    double t(double base) =>
        (base * s * _textScaleClamp(mq.textScaler.scale(1.0)))
            .clamp(base * 0.8, base * 1.25)
            .toDouble();

    final double maxTileWidth = (w <= 340 ? 96 : 118) * s;

    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: ProfileFlowTheme.pageBackground(context),
        body: ProfileFlowBody(
          extraTop: 6,
          child: Obx(() {
              final items = controller.daysList.isNotEmpty
                  ? controller.daysList
                  : _fallbackStaticDays();
              final selectedIds = controller.selectedDayIds;
              final selectedCount = selectedIds.length;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 16 * s),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Header(t: t, s: s, hPad: 0),
                          SizedBox(height: vGap),
                          SelectionSummaryCard(
                            cs: cs,
                            isDark: isDark,
                            selectedCount: selectedCount,
                            teal600: AppColors.teal600,
                            teal700: AppColors.teal700,
                            countFontSize: t(40),
                            labelFontSize: t(13.5),
                            outerRadius: 18 * s,
                            padH: 16 * s,
                            padV: 12 * s,
                          ),
                          SizedBox(height: vGap),
                          QuickPickBar<QuickPick>(
                            selected: () {
                              if (controller.isAllSelected) {
                                return {QuickPick.all};
                              }
                              if (controller.isWeekdaysSelected) {
                                return {QuickPick.weekdays};
                              }
                              if (controller.isWeekendSelected) {
                                return {QuickPick.weekend};
                              }
                              return <QuickPick>{};
                            }(),
                            onSelectionChanged: (set) async {
                              if (set.isEmpty) return;
                              HapticFeedback.selectionClick();
                              switch (set.first) {
                                case QuickPick.all:
                                  await controller.applyAll();
                                  break;
                                case QuickPick.weekdays:
                                  await controller.applyWeekdays();
                                  break;
                                case QuickPick.weekend:
                                  await controller.applyWeekend();
                                  break;
                              }
                            },
                            onClear: () async {
                              await controller.clearDaysSelectionEverywhere();
                            },
                            items: const [
                              QuickPickSegment(
                                value: QuickPick.all,
                                label: 'All',
                                icon: Icons.select_all_rounded,
                              ),
                              QuickPickSegment(
                                value: QuickPick.weekdays,
                                label: 'Weekdays',
                                icon: Icons.work_outline_rounded,
                              ),
                              QuickPickSegment(
                                value: QuickPick.weekend,
                                label: 'Weekend',
                                icon: Icons.weekend_outlined,
                              ),
                            ],
                            iconSize: 18 * s,
                            textSize: t(12.5),
                            height: 38 * s,
                            hPadding: 8 * s,
                            vPadding: 6 * s,
                            rowSpacing: 8 * s,
                            interRowClearGap: 8 * s,
                            clearTextSize: t(12),
                            clearHPad: 10 * s,
                            clearVPad: 8 * s,
                          ),
                          SizedBox(height: vGap),
                          _SectionLabel(
                            cs: cs,
                            title: 'Your week',
                            trailing: '$selectedCount of ${items.length}',
                            fontSize: t(13),
                          ),
                          SizedBox(height: 10 * s),
                          DaysGrid(
                            items: items,
                            selectedDayIds: selectedIds,
                            onToggle: (id) {
                              HapticFeedback.selectionClick();
                              controller.toggleDaySelection(id);
                            },
                            isDark: isDark,
                            cs: cs,
                            tileRadius: 16 * s,
                            maxTileWidth: maxTileWidth,
                            mainSpacing: 12 * s,
                            crossSpacing: 12 * s,
                            childAspectRatio: 1.18,
                            dayTextSize: t(20.5),
                          ),
                          SizedBox(height: 12 * s),
                          WorkoutTimeRangeSection(scale: s),
                          SizedBox(height: 8 * s),
                        ],
                      ),
                    ),
                  ),
                  _BottomBar(
                    cs: cs,
                    isDark: isDark,
                    s: s,
                    hPad: hPad,
                    enabled: selectedCount > 0,
                    selectedCount: selectedCount,
                    fontSize: t(15),
                    onBack: () => ProfileCompletionNavigation.goBackFrom(
                          ProfileCompletionProgress.stepSelectDays,
                        ),
                    onPressed: () async {
                      if (controller.selectedDayIds.isEmpty) {
                        EkaToast.show(
                          context,
                          message: 'Please select at least one day to continue',
                          type: EkaToastType.warning,
                        );
                        return;
                      }
                      final workout = Get.find<WorkoutTimeController>();
                      if (!workout.isValid) {
                        EkaToast.show(
                          context,
                          message: 'Please set start and end times',
                          type: EkaToastType.warning,
                        );
                        return;
                      }
                      HapticFeedback.lightImpact();
                      await controller.persistSelectedDays();
                      await workout.persistLocally();
                      await ProfileCompletionProgress.markYogaScheduleComplete();
                      ProfileCompletionNavigation.goToStep(
                        ProfileCompletionProgress.stepBmr,
                        clearStack: true,
                      );
                    },
                  ),
                ],
              );
            }),
        ),
      ),
    );
  }

  double _scale(double w) => (w / 390).clamp(0.82, 1.12).toDouble();
  double _textScaleClamp(double tf) => tf.clamp(0.9, 1.2).toDouble();

  List<SelectDaysEntity> _fallbackStaticDays() => const [
        SelectDaysEntity(id: 1, dayName: "Monday", shortName: "Mon"),
        SelectDaysEntity(id: 2, dayName: "Tuesday", shortName: "Tue"),
        SelectDaysEntity(id: 3, dayName: "Wednesday", shortName: "Wed"),
        SelectDaysEntity(id: 4, dayName: "Thursday", shortName: "Thu"),
        SelectDaysEntity(id: 5, dayName: "Friday", shortName: "Fri"),
        SelectDaysEntity(id: 6, dayName: "Saturday", shortName: "Sat"),
        SelectDaysEntity(id: 7, dayName: "Sunday", shortName: "Sun"),
      ];
}

// ───────────────────────── Header (plain, no card) ─────────────────────────
class _Header extends StatelessWidget {
  const _Header({required this.t, required this.s, required this.hPad});

  final double Function(double) t;
  final double s;
  final double hPad;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 4 * s),
      child: Column(
        children: [
          Text(
            'Choose Your Yoga Days',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: t(24),
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: ProfileFlowTheme.headingText(context),
            ),
          ),
          SizedBox(height: 8 * s),
          Text(
            'Pick the days you’d like to practice.\nYou can change this anytime.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: t(12.5),
              height: 1.5,
              color: ProfileFlowTheme.mutedText(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Section label ─────────────────────────
class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.cs,
    required this.title,
    required this.trailing,
    required this.fontSize,
  });

  final ColorScheme cs;
  final String title;
  final String trailing;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
        ),
        const Spacer(),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            trailing,
            key: ValueKey(trailing),
            style: GoogleFonts.poppins(
              fontSize: fontSize - 1,
              fontWeight: FontWeight.w500,
              color: AppColors.teal600,
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── Bottom bar ─────────────────────────
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.cs,
    required this.isDark,
    required this.s,
    required this.hPad,
    required this.enabled,
    required this.selectedCount,
    required this.fontSize,
    required this.onBack,
    required this.onPressed,
  });

  final ColorScheme cs;
  final bool isDark;
  final double s;
  final double hPad;
  final bool enabled;
  final int selectedCount;
  final double fontSize;
  final VoidCallback onBack;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = selectedCount == 0
        ? 'Next'
        : 'Next  ·  $selectedCount ${selectedCount == 1 ? 'day' : 'days'}';

    return SafeArea(
      top: false,
      child: Container(
      padding: EdgeInsets.fromLTRB(hPad, 12 * s, hPad, 14 * s),
      decoration: BoxDecoration(
        color: ProfileFlowTheme.pageBackground(context),
        border: Border(
          top: BorderSide(
            color: ProfileFlowTheme.border(context),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1 : 0.55,
        child: ProfileFlowDualNav(
          padding: EdgeInsets.zero,
          height: 52 * s,
          nextLabel: label,
          onBack: onBack,
          nextEnabledAppearance: enabled,
          onNext: onPressed,
        ),
      ),
      ),
    );
  }
}