import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../leaderboard/view/leaderboardpage.dart';
import '../../controller/home_controller.dart';
import '../../view/helpers/home_leaderboard_rank_helper.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../view/helpers/home_today_progress_snapshot.dart';
import '../../view/helpers/home_yoga_live_tracking_snapshot.dart';

/// 2×2 daily summary (calories, steps, yoga time, rank) per home mock.
class HomeDailyMetricsCard extends StatefulWidget {
  const HomeDailyMetricsCard({super.key});

  @override
  State<HomeDailyMetricsCard> createState() => _HomeDailyMetricsCardState();
}

class _HomeDailyMetricsCardState extends State<HomeDailyMetricsCard> {
  int? _rank;
  bool _rankLoading = true;

  static final _stepsFmt = NumberFormat.decimalPattern();

  @override
  void initState() {
    super.initState();
    _loadRank();
  }

  Future<void> _loadRank() async {
    final rank = await HomeLeaderboardRankHelper.todayRank();
    if (!mounted) return;
    setState(() {
      _rank = rank;
      _rankLoading = false;
    });
  }

  int _yogaHoldMinutes(HomeController controller) {
    final data = HomeYogaLiveTrackingSnapshot.fromController(controller);
    final mins = (data.elapsedSeconds / 60).round();
    return mins.clamp(0, 24 * 60);
  }

  void _openLeaderboard() {
    Get.to(() => const LeaderboardPage());
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<HomeController>()) {
      return const SizedBox.shrink();
    }

    return Obx(() {
      final controller = Get.find<HomeController>();
      HomeTodayProgressSnapshot.watchReactiveValues(controller);
      final progress = HomeTodayProgressSnapshot.fromController(controller);
      final pal = _MetricsPalette.of(context);

      final calories = progress.totalBurnKcal;
      final stepsText = _stepsFmt.format(progress.steps);
      final yogaMin = _yogaHoldMinutes(controller);
      final rankText = _rankLoading
          ? '…'
          : (_rank != null && _rank! > 0 ? '#$_rank' : '—');

      return Container(
        decoration: BoxDecoration(
          color: pal.cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: pal.border),
          boxShadow: [
            BoxShadow(
              color: pal.shadow,
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _MetricTile(
                      palette: pal,
                      icon: Icons.local_fire_department_rounded,
                      iconColor: const Color(0xFFE85D4C),
                      iconBg: const Color(0xFFFFE8E5),
                      label: 'Calories Burned',
                      value: '$calories kcal',
                    ),
                    const SizedBox(height: 18),
                    _MetricTile(
                      palette: pal,
                      icon: Icons.timer_rounded,
                      iconColor: const Color(0xFF3D5A80),
                      iconBg: const Color(0xFFE8EEF5),
                      label: 'Yoga Time',
                      value: '$yogaMin min',
                    ),
                  ],
                ),
              ),
              VerticalDivider(
                width: 28,
                thickness: 1,
                color: pal.divider,
              ),
              Expanded(
                child: Column(
                  children: [
                    _MetricTile(
                      palette: pal,
                      icon: Icons.directions_walk_rounded,
                      iconColor: AppColors.deepIndigo,
                      iconBg: const Color(0xFFE6ECFF),
                      label: 'Steps Today',
                      value: stepsText,
                    ),
                    const SizedBox(height: 18),
                    _MetricTile(
                      palette: pal,
                      icon: Icons.emoji_events_rounded,
                      iconColor: const Color(0xFFC9920A),
                      iconBg: const Color(0xFFFFF4D6),
                      label: 'Overall Rank',
                      value: rankText,
                      onTap: _openLeaderboard,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
    this.onTap,
  });

  final _MetricsPalette palette;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final badgeBg = isDark
        ? iconColor.withValues(alpha: 0.22)
        : iconBg;
    final badgeFg = isDark ? iconColor.withValues(alpha: 0.95) : iconColor;

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 22, color: badgeFg),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: palette.label,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: palette.value,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: content,
      ),
    );
  }
}

class _MetricsPalette {
  const _MetricsPalette({
    required this.cardBg,
    required this.border,
    required this.shadow,
    required this.label,
    required this.value,
    required this.divider,
  });

  final Color cardBg;
  final Color border;
  final Color shadow;
  final Color label;
  final Color value;
  final Color divider;

  factory _MetricsPalette.of(BuildContext context) {
    final dark = HomeScreenTheme.isDark(context);
    if (dark) {
      return _MetricsPalette(
        cardBg: const Color(0xFF12151C),
        border: AppColors.white.withValues(alpha: 0.08),
        shadow: Colors.black.withValues(alpha: 0.4),
        label: AppColors.white.withValues(alpha: 0.65),
        value: AppColors.white,
        divider: AppColors.white.withValues(alpha: 0.12),
      );
    }
    return _MetricsPalette(
      cardBg: AppColors.white,
      border: AppColors.deepIndigo.withValues(alpha: 0.1),
      shadow: Colors.black.withValues(alpha: 0.06),
      label: const Color(0xFF5C6B8A),
      value: const Color(0xFF0D1524),
      divider: const Color(0xFFE2E6EC),
    );
  }
}