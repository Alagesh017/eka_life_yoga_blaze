import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/common_widgets/exit_confirmation_dialog.dart';
import '../../../widgets/custom_appbar.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../custom_routines/view/create_routine_page.dart';
import '../../../app/core/config/globals.dart';
import '../controller/ask_ai_controller.dart';
import '../helpers/ask_ai_day_prefs.dart';
import '../widgets/ask_ai_analysing_loader.dart';
import '../widgets/orb_ui.dart';
import '../widgets/ask_ai_routine_apply_dialog.dart';
import '../widgets/ask_ai_replace_routine_dialog.dart';
import '../widgets/ask_ai_workout_days_sheet.dart';
import '../../home_screen/model/yoga_routine.dart';
import '../../home_screen/widgets/routine/routine_program_duration_dialog.dart';
import '../../home_screen/widgets/routine/routine_select_grid_tab.dart';

/// Shell tab: full-page AI loader while the backend analyses the profile,
/// then the health analysis + KNN routine suggestions fade in.
class AskAiTabPage extends StatefulWidget {
  const AskAiTabPage({super.key});

  @override
  State<AskAiTabPage> createState() => _AskAiTabPageState();
}

class _AskAiTabPageState extends State<AskAiTabPage> {
  /// The loader stays on screen at least this long so the animation is seen,
  /// even if the backend answers instantly.
  static const Duration _minLoaderTime = kAiBodyScanCycleDuration;

  AskAiController get controller => Get.find<AskAiController>();

  bool _minElapsed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_minLoaderTime, () {
      if (mounted) setState(() => _minElapsed = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldExit = await showExitConfirmationDialog(context);
        if (shouldExit == true) {
          SystemNavigator.pop();
        }
      },
      child: Obx(() {
        final incompleteGate = !controller.loading.value &&
            !controller.profileComplete.value;
        final showLoader = incompleteGate
            ? false
            : (controller.loading.value && controller.health.value == null) ||
                (controller.profileComplete.value && !_minElapsed);

        return Scaffold(
          backgroundColor:
              showLoader ? Colors.black : HomeScreenTheme.pageBackground(context),
          // No app bar while loading => truly full-page AI experience.
          appBar: showLoader
              ? null
              : const CustomAppBar(
                  imagePath: 'assets/app_logo.png',
                  showBrandTitle: true,
                  showMenu: true,
                  showHomeButton: false,
                  showBackButton: false,
                ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 650),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
            child: showLoader
                ? const SizedBox.expand(
                    key: ValueKey('ai-loader'),
                    child: AskAiAnalyzingLoader(),
                  )
                : SizedBox.expand(
                    key: const ValueKey('ai-content'),
                    child: _buildContent(context, isDark),
                  ),
          ),
        );
      }),
    );
  }

  Widget _buildContent(BuildContext context, bool isDark) {
    return FeatureSafeBody(
      child: Obx(() {
        if (!controller.profileComplete.value) {
          return RefreshIndicator(
            color: AppColors.tealCyan,
            onRefresh: controller.loadSuggestions,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              children: [
                _ProfileRequiredGate(
                  message: controller.profileIncompleteMessage.value ??
                      'Complete your profile to unlock personalised health analysis and routine suggestions.',
                  missing: controller.missingFields.toList(),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.tealCyan,
          onRefresh: controller.loadSuggestions,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              _Reveal(key: const ValueKey('hero'), child: _HeroStrip(isDark: isDark)),
              const SizedBox(height: 16),
              ...[
                _Reveal(
                  key: const ValueKey('health'),
                  delay: const Duration(milliseconds: 120),
                  child: _HealthAnalysisCard(
                    health: controller.health.value,
                    profile: controller.profile.value,
                  ),
                ),
                const SizedBox(height: 16),
                _Reveal(
                  key: const ValueKey('header'),
                  delay: const Duration(milliseconds: 240),
                  child: _SuggestionsHeader(
                    count: controller.suggestions.length,
                  ),
                ),
                const SizedBox(height: 8),
                if (controller.suggestions.isEmpty)
                  _EmptySuggestions(isDark: isDark)
                else
                  _Reveal(
                    key: const ValueKey('suggestion-grid'),
                    delay: const Duration(milliseconds: 320),
                    child: _AskAiSuggestionGrid(
                      controller: controller,
                      onSelectRoutine: (item) => _confirmApply(context, item),
                    ),
                  ),
              ],
            ],
          ),
        );
      }),
    );
  }

  Future<void> _confirmApply(
    BuildContext context,
    Map<String, dynamic> item,
  ) async {
    final name = (item['routine_name'] ?? 'this routine').toString();
    final newId = (item['routine_id'] as num?)?.toInt();
    if (newId == null) return;

    final replaceOk = await AskAiReplaceRoutineDialog.show(
      context: context,
      newRoutineName: name,
      newRoutineId: newId,
    );
    if (!replaceOk || !context.mounted) return;

    final oldDays = AskAiDayPrefs.readCurrent();
    final newDays = await controller.resolveTargetDays(item);
    if (!context.mounted) return;

    final routineDays =
        await controller.ensureRoutineWorkoutDays(item, newDays);
    final requiredCount = AskAiDayPrefs.routineDayCount(item, routineDays) > 0
        ? AskAiDayPrefs.routineDayCount(item, routineDays)
        : (routineDays.isNotEmpty ? routineDays.length : 0);
    final countMismatch =
        requiredCount > 0 && oldDays.length != requiredCount;

    if (countMismatch) {
      final choice = await AskAiRoutineApplyDialog.showDayMismatch(
        context: context,
        routineName: name,
        oldDays: oldDays,
        newDays: routineDays,
        suggestion: item,
      );
      if (!context.mounted) return;

      switch (choice) {
        case AskAiRoutineApplyResult.cancelled:
          return;
        case AskAiRoutineApplyResult.createCustom:
          await Globals.sharedPreferences.setBool('isEdit', false);
          await Globals.sharedPreferences.remove('data');
          await Get.to(() => CreateRoutinePage());
          return;
        case AskAiRoutineApplyResult.applyWithDaySync:
          await _finishApply(
            context,
            item,
            suggestedDays: routineDays,
            daysUpdated: true,
          );
          return;
      }
    }

    if (!context.mounted) return;
    await _finishApply(
      context,
      item,
      suggestedDays: routineDays,
      daysUpdated: !AskAiDayPrefs.areEqual(oldDays, routineDays),
    );
  }

  Future<void> _finishApply(
    BuildContext context,
    Map<String, dynamic> item, {
    required List<int> suggestedDays,
    required bool daysUpdated,
  }) async {
    final name = (item['routine_name'] ?? '').toString();
    final userDaysBefore = AskAiDayPrefs.readCurrent();

    final routineDays =
        await controller.ensureRoutineWorkoutDays(item, suggestedDays);
    final requiredCount = AskAiDayPrefs.routineDayCount(item, routineDays) > 0
        ? AskAiDayPrefs.routineDayCount(item, routineDays)
        : (routineDays.isNotEmpty ? routineDays.length : 0);

    List<int> workoutDays = routineDays;
    if (requiredCount > 0) {
      final picked = await AskAiWorkoutDaysSheet.show(
        context: context,
        requiredCount: requiredCount,
        suggestedDays: routineDays,
        routineName: name,
      );
      if (picked == null || !context.mounted) return;
      workoutDays = picked;
    } else if (workoutDays.isEmpty) {
      workoutDays = await controller.ensureRoutineWorkoutDays(item);
    }

    final daysWereUpdated = daysUpdated ||
        !AskAiDayPrefs.areEqual(userDaysBefore, workoutDays);

    String? weeklyNote;
    if (workoutDays.isNotEmpty) {
      weeklyNote =
          'Yoga each week on ${AskAiDayPrefs.formatDayNames(workoutDays)} '
          '(${AskAiDayPrefs.dayCountLabel(workoutDays.length)} per week).';
    }
    final programDays = await showRoutineProgramDurationDialog(
      context,
      weeklyScheduleNote: weeklyNote,
    );
    if (programDays == null || !context.mounted) return;

    final ok = await controller.applySuggestion(
      item,
      updatePreferredDays: true,
      programDays: programDays,
      workoutDays: workoutDays,
    );
    if (!context.mounted) return;
    _snackApplyResult(
      context,
      ok: ok,
      daysUpdated: daysWereUpdated,
      appliedDays: AskAiDayPrefs.readCurrent(),
      programDays: programDays,
    );
  }

  void _snackApplyResult(
    BuildContext context, {
    required bool ok,
    required bool daysUpdated,
    List<int>? appliedDays,
    int? programDays,
  }) {
    final days = appliedDays ?? [];
    final schedule = days.isNotEmpty
        ? ' Yoga on ${AskAiDayPrefs.formatDayNames(days)}.'
        : '';
    final length = programDays != null
        ? ' Following it for $programDays calendar days.'
        : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? daysUpdated
                  ? 'Routine is active.$length$schedule'
                  : 'Routine is active.$length$schedule'
              : 'Could not apply routine. Try again.',
          style: GoogleFonts.poppins(fontSize: 13),
        ),
      ),
    );
  }
}

/// Fade + slide-up entrance, used to stagger the results after the loader.
class _Reveal extends StatefulWidget {
  const _Reveal({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

class _HeroStrip extends StatelessWidget {
  const _HeroStrip({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1E2749), const Color(0xFF12182E)]
              : [const Color(0xFFF0EDFF), const Color(0xFFE3F6FC)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.tealCyan.withValues(alpha: isDark ? 0.12 : 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.lavenderPurple,
                        AppColors.tealCyan,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    size: 26,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Personalised analyse',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: HomeScreenTheme.headingText(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Routines are ranked from your profile (BMI, shape, goals). '
              'Each plan uses a fixed number of workout days per week until you change routine or days.',
              style: GoogleFonts.poppins(
                fontSize: 13,
                height: 1.45,
                color: HomeScreenTheme.mutedText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileRequiredGate extends StatelessWidget {
  const _ProfileRequiredGate({
    required this.message,
    required this.missing,
  });

  final String message;
  final List<String> missing;

  static String _labelForField(String key) {
    switch (key) {
      case 'gender':
        return 'Gender';
      case 'height':
        return 'Height';
      case 'weight':
        return 'Weight';
      case 'body_shape':
        return 'Body shape';
      case 'age_or_dob':
        return 'Age or date of birth';
      default:
        return key.replaceAll('_', ' ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.tealCyan;
    final heading = HomeScreenTheme.headingText(context);

    return Column(
      children: [
        const SizedBox(height: 12),
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                AppColors.lavenderPurple.withValues(alpha: 0.85),
                accent,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.person_outline_rounded,
            size: 44,
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Complete your profile',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 22,
            height: 1.25,
            color: heading,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Analyse needs your profile before it can run health analysis and suggest routines.',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 14,
            height: 1.45,
            color: HomeScreenTheme.mutedText(context),
          ),
        ),
        const SizedBox(height: 20),
        DecoratedBox(
          decoration: BoxDecoration(
            color: HomeScreenTheme.cardSurface(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  message,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    height: 1.45,
                    color: HomeScreenTheme.bodyText(context),
                  ),
                ),
                if (missing.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Still needed',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: HomeScreenTheme.mutedText(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: missing.map((field) {
                      return Chip(
                        label: Text(
                          _labelForField(field),
                          style: GoogleFonts.poppins(fontSize: 12),
                        ),
                        backgroundColor:
                            accent.withValues(alpha: 0.12),
                        side: BorderSide(
                          color: accent.withValues(alpha: 0.35),
                        ),
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () =>
                ProfileCompletionNavigation.beginWizardFromStart(
              clearStack: false,
            ),
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Complete profile'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryButtonColor,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Pull down to refresh after you save your profile.',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: HomeScreenTheme.mutedText(context),
          ),
        ),
      ],
    );
  }
}

class _HealthAnalysisCard extends StatelessWidget {
  const _HealthAnalysisCard({this.health, this.profile});

  final Map<String, dynamic>? health;
  final Map<String, dynamic>? profile;

  Color _accentForCategory(String? cat) {
    switch (cat) {
      case 'underweight':
      case 'severely_underweight':
        return AppColors.electricBlue;
      case 'normal':
        return AppColors.tealCyan;
      case 'overweight':
        return const Color(0xFFFF8A3D);
      default:
        return AppColors.lavenderPurple;
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = health?['label']?.toString() ?? 'Health summary';
    final desc = health?['description']?.toString() ?? '';
    final bmi = health?['bmi'];
    final cat = health?['category']?.toString();
    final accent = _accentForCategory(cat);

    final age = profile?['age'];
    final bmr = profile?['bmr'];
    final shape = profile?['body_shape'];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        color: HomeScreenTheme.cardSurface(context),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Body health analysis',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: HomeScreenTheme.headingText(context),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
                if (bmi != null) ...[
                  const SizedBox(width: 10),
                  Text(
                    'BMI $bmi',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: HomeScreenTheme.bodyText(context),
                    ),
                  ),
                ],
              ],
            ),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                desc,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  height: 1.4,
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (age != null) _ChipMeta('Age $age'),
                if (bmr != null) _ChipMeta('BMR ${bmr.toString()}'),
                if (shape != null) _ChipMeta('$shape'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipMeta extends StatelessWidget {
  const _ChipMeta(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    return Chip(
      label: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 11,
          color: isDark ? AppColors.white70 : AppColors.black90,
        ),
      ),
      backgroundColor: isDark
          ? Colors.white.withValues(alpha: 0.08)
          : AppColors.grey200.withValues(alpha: 0.35),
      side: BorderSide(
        color: isDark
            ? Colors.white.withValues(alpha: 0.12)
            : AppColors.grey300,
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _SuggestionsHeader extends StatelessWidget {
  const _SuggestionsHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Top matches',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: HomeScreenTheme.headingText(context),
          ),
        ),
        const SizedBox(width: 8),
        Builder(builder: (context) {
          final isDark = HomeScreenTheme.isDark(context);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.tealCyan.withValues(alpha: 0.22)
                  : AppColors.tealCyan.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: isDark ? AppColors.tealCyan : AppColors.teal700,
              ),
            ),
          );
        }),
      ],
    );
  }
}

/// Same grid cards as [RoutineSelectionPage] / basic tab (`compactListLayout: false`).
class _AskAiSuggestionGrid extends StatelessWidget {
  const _AskAiSuggestionGrid({
    required this.controller,
    required this.onSelectRoutine,
  });

  final AskAiController controller;
  final void Function(Map<String, dynamic> item) onSelectRoutine;

  Map<String, dynamic>? _itemForRoutine(YogaRoutine routine) {
    for (final item in controller.suggestions) {
      final id = (item['routine_id'] as num?)?.toInt();
      if (id != null && id == routine.id) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.suggestions.length;
      controller.routineJsonCache.length;
      controller.yogaPoseById.length;
      controller.applying.value;
      controller.applyingRoutineId.value;

      final routines = <YogaRoutine>[];
      for (final item in controller.suggestions) {
        final routine = controller.yogaRoutineForSuggestionSync(item);
        if (routine == null) {
          routines.clear();
          break;
        }
        routines.add(routine);
      }

      if (controller.suggestions.isNotEmpty && routines.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        );
      }

      final selectedId =
          Globals.sharedPreferences.getInt('selected_routine') ??
              Globals.sharedPreferences.getInt('selectedRoutineId') ??
              Globals.sharedPreferences.getInt('selected_routine_id');

      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 8),
        child: RoutineSelectGridTab(
          routines: routines,
          poseMap: Map.from(controller.yogaPoseById),
          shrinkWrap: true,
          confirmBeforeSelect: false,
          compactListLayout: false,
          allowedDays: AskAiDayPrefs.readCurrent(),
          selectedRoutineId: selectedId,
          saving: controller.applying.value,
          savingId: controller.applyingRoutineId.value,
          onSelectPressed: (routine) {
            final item = _itemForRoutine(routine);
            if (item != null) onSelectRoutine(item);
          },
        ),
      );
    });
  }
}

class _EmptySuggestions extends StatelessWidget {
  const _EmptySuggestions({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        'No routines with suggestion metadata yet. Ask your admin to upload sample profiles per routine in the dashboard.',
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(
          fontSize: 13,
          color: HomeScreenTheme.mutedText(context),
        ),
      ),
    );
  }
}
