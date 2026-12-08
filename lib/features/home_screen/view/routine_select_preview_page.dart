import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../widgets/eka_widgets.dart';
import 'helpers/home_screen_theme.dart';
import '../model/yoga_pose.dart';
import '../model/yoga_routine.dart';
import '../widgets/routine/routine_select_yoga_list.dart';

/// Full-screen yoga list preview for a routine (replaces bottom-sheet Preview).
class RoutineSelectPreviewPage extends StatelessWidget {
  const RoutineSelectPreviewPage({
    super.key,
    required this.routine,
    required this.poseMap,
    required this.allowedDays,
    this.onSelect,
    this.isSelected = false,
    this.isSaving = false,
  });

  final YogaRoutine routine;
  final Map<int, YogaPose> poseMap;
  final List<int> allowedDays;
  final VoidCallback? onSelect;
  final bool isSelected;
  final bool isSaving;

  static Future<void> open(
    BuildContext context, {
    required YogaRoutine routine,
    required Map<int, YogaPose> poseMap,
    required List<int> allowedDays,
    VoidCallback? onSelect,
    bool isSelected = false,
    bool isSaving = false,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoutineSelectPreviewPage(
          routine: routine,
          poseMap: poseMap,
          allowedDays: allowedDays,
          onSelect: onSelect,
          isSelected: isSelected,
          isSaving: isSaving,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = HomeScreenTheme.isDark(context);
    final accent = HomeScreenTheme.detailPrimary(context);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: HomeScreenTheme.routinePickerBackground(context),
      extendBodyBehindAppBar: true,
      appBar: EkaAppBar(
        title: routine.name,
        showBackButton: true,
        centerTitle: true,
        showLogo: false,
      ),
      body: Column(
            children: [
              SizedBox(height: MediaQuery.paddingOf(context).top + kToolbarHeight),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    if (routine.metadata != null && routine.metadata!.isNotEmpty)
                      YogaList(
                        routine: routine,
                        poseMap: poseMap,
                        accent: accent,
                        allowedDays: allowedDays,
                      ),
                  ],
                ),
              ),
              if (onSelect != null)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: (isSelected || isSaving) ? null : onSelect,
                        icon: isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(isSelected ? Icons.check_circle : Icons.check),
                        label: Text(
                          isSaving
                              ? 'Saving…'
                              : (isSelected ? 'Selected' : 'Select routine'),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: isSelected
                              ? (dark
                                  ? const Color(0xFF4A5D73)
                                  : cs.surfaceContainerHighest)
                              : (dark
                                  ? const Color(0xFF7AD4E8)
                                  : accent),
                          foregroundColor: isSelected
                              ? AppColors.white
                              : (dark
                                  ? AppColors.deepIndigo
                                  : AppColors.white),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
      ),
    );
  }
}