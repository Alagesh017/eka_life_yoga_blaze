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
import '../controller/ask_ai_controller.dart';
import '../helpers/ask_ai_day_prefs.dart';
import '../widgets/ask_ai_analysing_loader.dart';
import '../widgets/ask_ai_routine_apply_dialog.dart';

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
  static const Duration _minLoaderTime = Duration(milliseconds: 2600);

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
        final busy =
            controller.loading.value && controller.health.value == null;
        final showLoader = busy || !_minElapsed;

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
        return RefreshIndicator(
          color: AppColors.tealCyan,
          onRefresh: controller.loadSuggestions,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              _Reveal(key: const ValueKey('hero'), child: _HeroStrip(isDark: isDark)),
              const SizedBox(height: 16),
              if (controller.errorMessage.value != null)
                _ErrorBanner(message: controller.errorMessage.value!),
              if (!controller.profileComplete.value)
                _Reveal(
                  key: const ValueKey('incomplete'),
                  delay: const Duration(milliseconds: 120),
                  child: _IncompleteProfileCard(
                    missing: controller.missingFields.toList(),
                  ),
                )
              else ...[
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
                  ...List.generate(controller.suggestions.length, (i) {
                    final item = controller.suggestions[i];
                    return _Reveal(
                      key: ValueKey('tile-$i'),
                      delay: Duration(milliseconds: 320 + 90 * (i > 8 ? 8 : i)),
                      child: _RoutineSuggestionTile(
                        item: item,
                        applying: controller.applying.value,
                        onApply: () => _confirmApply(context, item),
                      ),
                    );
                  }),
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
    final oldDays = AskAiDayPrefs.readCurrent();
    final newDays = await controller.resolveTargetDays(item);
    if (!context.mounted) return;

    final confirmed = await AskAiRoutineApplyDialog.confirm(
      context: context,
      routineName: name,
      oldDays: oldDays,
      newDays: newDays,
      suggestion: item,
    );

    if (confirmed != true) return;

    final mustSyncDays = AskAiDayPrefs.shouldSyncDays(
      oldDays,
      newDays,
      suggestion: item,
    );

    final ok = await controller.applySuggestion(
      item,
      updatePreferredDays: mustSyncDays,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? mustSyncDays
                  ? 'Routine active with updated workout days.'
                  : 'Routine updated.'
              : 'Could not apply routine. Try again.',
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
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1A1F3A), const Color(0xFF12182E)]
              : [AppColors.softLavender, const Color(0xFFE8F4FC)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (b) => const LinearGradient(
                colors: [
                  AppColors.lavenderPurple,
                  AppColors.tealCyan,
                  AppColors.electricBlue,
                ],
              ).createShader(b),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 40,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Routines picked for your body, goals, and schedule.',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  height: 1.35,
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        message,
        style: GoogleFonts.poppins(
          color: Colors.red.shade700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _IncompleteProfileCard extends StatelessWidget {
  const _IncompleteProfileCard({required this.missing});

  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Complete your profile',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We need gender, height, weight, body shape, and age/DOB to analyze your health and suggest routines.',
              style: GoogleFonts.poppins(fontSize: 13, height: 1.4),
            ),
            if (missing.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Missing: ${missing.join(', ')}',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => ProfileCompletionNavigation.beginWizardFromStart(
                clearStack: false,
              ),
              child: const Text('Complete profile'),
            ),
          ],
        ),
      ),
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
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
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
    return Chip(
      label: Text(text, style: GoogleFonts.poppins(fontSize: 11)),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _SuggestionsHeader extends StatelessWidget {
  const _SuggestionsHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Suggested routines ($count)',
      style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15),
    );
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

class _RoutineSuggestionTile extends StatelessWidget {
  const _RoutineSuggestionTile({
    required this.item,
    required this.applying,
    required this.onApply,
  });

  final Map<String, dynamic> item;
  final bool applying;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final name = item['routine_name']?.toString() ?? 'Routine';
    final match = (item['match_percent'] as num?)?.toInt() ?? 0;
    final difficulty = item['difficulty_level']?.toString();
    final days = item['days_list'];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                Text(
                  '$match% match',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    color: AppColors.tealCyan,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            if (difficulty != null) ...[
              const SizedBox(height: 4),
              Text(
                difficulty,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            ],
            if (days is List && days.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Workout days: ${AskAiDayPrefs.formatDayNames(
                  AskAiDayPrefs.fromSuggestion(item),
                )}',
                style: GoogleFonts.poppins(fontSize: 11),
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: applying ? null : onApply,
                child: applying
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Use this routine'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}