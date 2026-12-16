// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'generic_breathing_screen.dart';
import 'meditation_tracking_screen.dart';
import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../widgets/common_widgets/exit_confirmation_dialog.dart';
import '../../../widgets/custom_appbar.dart';
import '../../subscription/controller/subscription_controller.dart';
import '../controller/meditation_home_controller.dart';
import '../widgets/meditation_technique_grid_card.dart';
import '../widgets/meditation_weekly_dashboard.dart';
import '../../../app/navigation/routes/routes.dart';
import 'package:go_router/go_router.dart';

class MeditationHomePage extends StatefulWidget {
  const MeditationHomePage({super.key});

  @override
  State<MeditationHomePage> createState() => _MeditationHomePageState();
}

class _MeditationHomePageState extends State<MeditationHomePage> {
  late final MeditationHomeController _homeController =
      Get.find<MeditationHomeController>();

  static const int _initialTechniqueCount = 4;
  bool _showAllTechniques = false;

  static final List<_MeditationEntry> _entries = [
    const _MeditationEntry(
      featureKey: 'deep_belly_breathing',
      title: 'Deep Belly Breathing',
      subtitle: 'Diaphragmatic',
      description: 'Belly rises on inhale · Exhale through mouth',
      color: Color(0xFF1565C0),
      thumbnailPath: 'assets/Meditation/inhale.png',
      config: BreathingConfig(
        title: 'Deep Belly Breathing',
        subtitle: 'Diaphragmatic',
        benefits: 'Relaxation & better oxygen flow',
        instructions: [
          'Place one hand on chest, one on belly',
          'Inhale through nose — belly rises',
          'Exhale slowly through mouth',
        ],
        phases: [
          BreathPhase(
            label: 'Inhale',
            seconds: 4,
            imagePath: 'assets/Meditation/inhale.png',
            color: Color(0xFF1565C0),
            description: 'Breathe in slowly through your nose',
            expand: true,
          ),
          BreathPhase(
            label: 'Exhale',
            seconds: 6,
            imagePath: 'assets/Meditation/enhale.png',
            color: Color(0xFF2E7D32),
            description: 'Breathe out slowly through your mouth',
            expand: false,
          ),
        ],
      ),
    ),
    const _MeditationEntry(
      featureKey: 'box_breathing',
      title: 'Box Breathing',
      subtitle: '4-4-4-4',
      description: 'Inhale · Hold · Exhale · Hold — 4 sec each',
      color: Color(0xFF6A1B9A),
      thumbnailPath: 'assets/Meditation/box_inhale.png',
      config: BreathingConfig(
        title: 'Box Breathing',
        subtitle: '4-4-4-4',
        benefits: 'Focus & calm mind',
        instructions: [
          'Inhale slowly for 4 seconds',
          'Hold your breath for 4 seconds',
          'Exhale slowly for 4 seconds',
          'Hold empty lungs for 4 seconds',
        ],
        phases: [
          BreathPhase(
            label: 'Inhale',
            seconds: 4,
            imagePath: 'assets/Meditation/box_inhale.png',
            color: Color(0xFF1565C0),
            description: 'Breathe in slowly',
            expand: true,
          ),
          BreathPhase(
            label: 'Hold',
            seconds: 4,
            imagePath: 'assets/Meditation/box_hold.png',
            color: Color(0xFF6A1B9A),
            description: 'Hold your breath',
            expand: null,
          ),
          BreathPhase(
            label: 'Exhale',
            seconds: 4,
            imagePath: 'assets/Meditation/box_exhale.png',
            color: Color(0xFF2E7D32),
            description: 'Breathe out slowly',
            expand: false,
          ),
          BreathPhase(
            label: 'Hold',
            seconds: 4,
            imagePath: 'assets/Meditation/box_hold.png',
            color: Color(0xFFFF7043),
            description: 'Hold — empty lungs',
            expand: null,
          ),
        ],
      ),
    ),
    const _MeditationEntry(
      featureKey: 'alternate_nostril_breathing',
      title: 'Alternate Nostril Breathing',
      subtitle: 'Nadi Shodhana',
      description: 'Close one nostril · Switch · Repeat',
      color: Color(0xFF00897B),
      thumbnailPath: 'assets/Meditation/nostril_left.png',
      config: BreathingConfig(
        title: 'Alternate Nostril Breathing',
        subtitle: 'Nadi Shodhana',
        benefits: 'Balance mind & reduce stress',
        instructions: [
          'Sit comfortably, right hand raised to nose',
          'Close right nostril with thumb, inhale through left',
          'Close left nostril with ring finger, release thumb',
          'Exhale through right nostril, then repeat switching sides',
        ],
        phases: [
          BreathPhase(
            label: 'Left Inhale',
            seconds: 4,
            imagePath: 'assets/Meditation/nostril_left.png',
            color: Color(0xFF1565C0),
            description: 'Inhale through left nostril',
            expand: true,
          ),
          BreathPhase(
            label: 'Right Exhale',
            seconds: 4,
            imagePath: 'assets/Meditation/nostril_right.png',
            color: Color(0xFF00897B),
            description: 'Exhale through right nostril',
            expand: false,
          ),
        ],
      ),
    ),
    const _MeditationEntry(
      featureKey: '4_7_8_breathing',
      title: '4-7-8 Breathing',
      subtitle: 'Relaxing breath',
      description: 'Inhale 4s · Hold 7s · Exhale 8s',
      color: Color(0xFF283593),
      thumbnailPath: 'assets/Meditation/478_inhale.png',
      config: BreathingConfig(
        title: '4-7-8 Breathing',
        subtitle: 'Relaxing breath',
        benefits: 'Sleep & anxiety relief',
        instructions: [
          'Place tip of tongue behind upper front teeth',
          'Exhale completely through mouth',
          'Close mouth, inhale quietly through nose for 4 seconds',
          'Hold breath for 7 seconds, then exhale through mouth for 8 seconds',
        ],
        phases: [
          BreathPhase(
            label: 'Inhale',
            seconds: 4,
            imagePath: 'assets/Meditation/478_inhale.png',
            color: Color(0xFF1565C0),
            description: 'Inhale quietly through nose',
            expand: true,
          ),
          BreathPhase(
            label: 'Hold',
            seconds: 7,
            imagePath: 'assets/Meditation/478_hold.png',
            color: Color(0xFF6A1B9A),
            description: 'Hold your breath',
            expand: null,
          ),
          BreathPhase(
            label: 'Exhale',
            seconds: 8,
            imagePath: 'assets/Meditation/478_exhale.png',
            color: Color(0xFF2E7D32),
            description: 'Exhale completely through mouth',
            expand: false,
          ),
        ],
      ),
    ),
    const _MeditationEntry(
      featureKey: 'lions_breath',
      title: "Lion's Breath",
      subtitle: 'Simhasana',
      description: 'Inhale deep · Exhale with tongue out & "ha"',
      color: Color(0xFFE64A19),
      thumbnailPath: 'assets/Meditation/lion_exhale.png',
      config: BreathingConfig(
        title: "Lion's Breath",
        subtitle: 'Simhasana',
        benefits: 'Release tension & fun for kids',
        instructions: [
          'Sit comfortably with hands on knees',
          'Inhale deeply through your nose',
          'Open mouth wide, stick tongue out toward chin',
          'Exhale forcefully making a "ha" sound',
        ],
        phases: [
          BreathPhase(
            label: 'Inhale',
            seconds: 4,
            imagePath: 'assets/Meditation/lion_inhale.png',
            color: Color(0xFF1565C0),
            description: 'Inhale deeply through nose',
            expand: true,
          ),
          BreathPhase(
            label: 'Exhale "Ha!"',
            seconds: 3,
            imagePath: 'assets/Meditation/lion_exhale.png',
            color: Color(0xFFE64A19),
            description: 'Tongue out — roar it out loudly!',
            expand: false,
          ),
        ],
      ),
    ),
    const _MeditationEntry(
      featureKey: 'pursed_lip_breathing',
      title: 'Pursed Lip Breathing',
      subtitle: 'Controlled breath',
      description: 'Inhale through nose · Exhale through pursed lips',
      color: Color(0xFF2E7D32),
      thumbnailPath: 'assets/Meditation/pursed_inhale.png',
      config: BreathingConfig(
        title: 'Pursed Lip Breathing',
        subtitle: 'Controlled breath',
        benefits: 'Control breathing & lung strength',
        instructions: [
          'Relax your neck and shoulders',
          'Breathe in slowly through nose for 2 seconds',
          'Pucker lips as if blowing a candle slowly',
          'Breathe out through pursed lips for 4 seconds',
        ],
        phases: [
          BreathPhase(
            label: 'Inhale',
            seconds: 2,
            imagePath: 'assets/Meditation/pursed_inhale.png',
            color: Color(0xFF1565C0),
            description: 'Inhale slowly through nose',
            expand: true,
          ),
          BreathPhase(
            label: 'Exhale',
            seconds: 4,
            imagePath: 'assets/Meditation/pursed_exhale.png',
            color: Color(0xFF2E7D32),
            description: 'Exhale slowly through pursed lips',
            expand: false,
          ),
        ],
      ),
    ),
    const _MeditationEntry(
      featureKey: 'balloon_breathing',
      title: 'Balloon Breathing',
      subtitle: "Kids' Favourite 🎈",
      description: 'Big inhale → slow long exhale',
      color: Color(0xFF00838F),
      thumbnailPath: 'assets/Meditation/balloon_inhale.png',
      config: BreathingConfig(
        title: 'Balloon Breathing',
        subtitle: "Kids' Favourite 🎈",
        benefits: 'Fun + improves lung capacity',
        instructions: [
          'Imagine you are holding a big balloon',
          'Take a big deep breath in to fill the balloon',
          'Exhale slowly and steadily — watch it grow!',
          'Feel calm and happy with every breath',
        ],
        phases: [
          BreathPhase(
            label: 'Inhale',
            seconds: 4,
            imagePath: 'assets/Meditation/balloon_inhale.png',
            color: Color(0xFF0097A7),
            description: 'Big inhale — fill the balloon!',
            expand: true,
          ),
          BreathPhase(
            label: 'Exhale',
            seconds: 6,
            imagePath: 'assets/Meditation/balloon_exhale.png',
            color: Color(0xFFFF7043),
            description: 'Slow exhale — inflate it!',
            expand: false,
          ),
        ],
      ),
    ),
    const _MeditationEntry(
      featureKey: 'bumblebee_breath',
      title: 'Bumblebee Breath',
      subtitle: 'Bhramari',
      description: 'Inhale deep · Exhale humming "mmm"',
      color: Color(0xFFF57F17),
      thumbnailPath: 'assets/Meditation/bee_inhale.png',
      config: BreathingConfig(
        title: 'Bumblebee Breath',
        subtitle: 'Bhramari',
        benefits: 'Calm brain & improve focus',
        instructions: [
          'Sit comfortably and close your eyes',
          'Place thumbs gently in ears, fingers resting on face',
          'Inhale deeply through nose',
          'Exhale making a soft humming "mmm" sound',
        ],
        phases: [
          BreathPhase(
            label: 'Inhale',
            seconds: 4,
            imagePath: 'assets/Meditation/bee_inhale.png',
            color: Color(0xFFF9A825),
            description: 'Inhale deeply through nose',
            expand: true,
          ),
          BreathPhase(
            label: 'Hum "mmm"',
            seconds: 6,
            imagePath: 'assets/Meditation/bee_exhale.png',
            color: Color(0xFFE65100),
            description: 'Exhale humming "mmm"...',
            expand: false,
          ),
        ],
      ),
    ),
  ];

  bool _isUnlocked(_MeditationEntry entry) {
    return _homeController.isFeatureUnlocked(entry.featureKey);
  }

  void _onCardTap(_MeditationEntry entry) {
    if (Get.isRegistered<SubscriptionController>() &&
        SubscriptionController.to.isMeditationFeaturesLoading.value) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Loading meditation access…',
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_isUnlocked(entry)) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GenericBreathingScreen(config: entry.config),
        ),
      ).then((_) => _homeController.loadWeeklyReport());
    } else {
      _showUpgradeDialog(entry.title);
    }
  }

  void _showUpgradeDialog(String meditationName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HomeScreenTheme.cardSurface(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.lock_rounded,
                color: AppColors.tealStart, size: 26),
            const SizedBox(width: 8),
            Text(
              'Premium Feature',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: HomeScreenTheme.headingText(ctx),
              ),
            ),
          ],
        ),
        content: Text(
          '"$meditationName" is not available in your current plan.\n\nUpgrade your subscription to unlock all meditation techniques.',
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: HomeScreenTheme.mutedText(ctx),
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Not Now',
              style: GoogleFonts.poppins(
                color: HomeScreenTheme.subtleText(ctx),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              GoRouter.of(context).push(Routes.subscriptionPlan);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.tealStart,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 10,
              ),
            ),
            child: Text(
              'Upgrade Plan',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onRefresh() async {
    await Future.wait([
      _homeController.refreshFeatures(),
      _homeController.loadWeeklyReport(),
    ], eagerError: false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldExit = await showExitConfirmationDialog(context);
        if (shouldExit == true) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: HomeScreenTheme.pageBackground(context),
        appBar: const CustomAppBar(
          imagePath: 'assets/app_logo.png',
          showBrandTitle: true,
          showBackButton: false,
          showMenu: true,
          showHomeButton: false,
        ),
        body: FeatureSafeBody(
          child: RefreshIndicator(
            color: AppColors.tealStart,
            backgroundColor: HomeScreenTheme.cardSurface(context),
            onRefresh: _onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 80),
              children: [
                _buildIntroStrip(context),
                const SizedBox(height: 14),
                Obx(
                  () => MeditationWeeklyDashboard(
                    isLoading: _homeController.weeklyLoading.value,
                    dailySeconds: _homeController.dailySeconds.toList(),
                    weekTotalSeconds: _homeController.weekTotalSeconds.value,
                    totalSessions: _homeController.weekTotalSessions.value,
                    averageSessionLabel:
                        _homeController.weekAverageLabel.value,
                    onViewDetails: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MeditationTrackingScreen(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _buildTechniquesSection(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntroStrip(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: HomeScreenTheme.brandGradient(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.self_improvement_rounded,
            color: AppColors.white,
            size: 26,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Breathing & calm',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: HomeScreenTheme.headingText(context),
                ),
              ),
              Text(
                'Your week at a glance, then pick a technique',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTechniquesSection(BuildContext context) {
    if (!Get.isRegistered<SubscriptionController>()) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.tealStart),
        ),
      );
    }

    return Obx(() {
      final sub = SubscriptionController.to;
      if (sub.isMeditationFeaturesLoading.value &&
          sub.meditationFeatures.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.tealStart),
          ),
        );
      }

      final visibleCount = _showAllTechniques
          ? _entries.length
          : _initialTechniqueCount.clamp(0, _entries.length);
      final visible = _entries.take(visibleCount).toList();
      final hiddenCount = _entries.length - visibleCount;
      final rowCount = (visible.length / 2).ceil();
      const aspectRatio = 0.78;
      final gridH = rowCount * ((MediaQuery.sizeOf(context).width - 52) / 2 / aspectRatio) +
          (rowCount - 1) * 12;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Techniques',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HomeScreenTheme.headingText(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a card to start — locked items need Pro',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: HomeScreenTheme.mutedText(context),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: gridH,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: aspectRatio,
              ),
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final e = visible[index];
                return MeditationTechniqueGridCard(
                  title: e.title,
                  subtitle: e.subtitle,
                  thumbnailPath: e.thumbnailPath,
                  accentColor: e.color,
                  isUnlocked: _isUnlocked(e),
                  onTap: () => _onCardTap(e),
                );
              },
            ),
          ),
          if (!_showAllTechniques && hiddenCount > 0) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: () =>
                    setState(() => _showAllTechniques = true),
                icon: Icon(
                  Icons.expand_more_rounded,
                  color: HomeScreenTheme.detailPrimary(context),
                ),
                label: Text(
                  'Show $hiddenCount more',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: HomeScreenTheme.detailPrimary(context),
                  ),
                ),
              ),
            ),
          ] else if (_showAllTechniques && _entries.length > _initialTechniqueCount) ...[
            const SizedBox(height: 4),
            Center(
              child: TextButton.icon(
                onPressed: () =>
                    setState(() => _showAllTechniques = false),
                icon: Icon(
                  Icons.expand_less_rounded,
                  color: HomeScreenTheme.mutedText(context),
                ),
                label: Text(
                  'Show less',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: HomeScreenTheme.mutedText(context),
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    });
  }
}

// ── Data class ────────────────────────────────────────────────────────────────

class _MeditationEntry {
  final String featureKey;
  final String title;
  final String subtitle;
  final String description;
  final Color color;
  final String thumbnailPath;
  final BreathingConfig config;

  const _MeditationEntry({
    required this.featureKey,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.color,
    required this.thumbnailPath,
    required this.config,
  });
}
