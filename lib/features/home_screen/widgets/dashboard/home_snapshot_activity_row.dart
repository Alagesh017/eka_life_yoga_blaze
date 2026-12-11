import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../view/helpers/home_screen_theme.dart';
import '../../view/helpers/home_today_progress_snapshot.dart';
import '../../view/helpers/home_activity_navigation.dart';

class HomeSnapshotActivityRow extends StatelessWidget {
  const HomeSnapshotActivityRow({
    super.key,
    required this.snapshot,
  });

  final HomeTodayProgressSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final stepsMain = _formatStepsRatio(snapshot.steps, snapshot.stepGoal);
    final medMain =
        '${snapshot.meditationMinutes} / ${snapshot.meditationGoalMin}';

    return Row(
      children: [
        Expanded(
          child: _ActivitySnapshotCard(
            icon: Icons.directions_walk_rounded,
            title: 'Daily steps',
            value: stepsMain,
            badge: snapshot.stepsRemaining > 0
                ? '${_compact(snapshot.stepsRemaining)} left'
                : 'Goal reached',
            onOpen: () => HomeActivityNavigation.openSteps(context),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActivitySnapshotCard(
            icon: Icons.self_improvement_rounded,
            title: 'Meditation',
            value: medMain,
            badge: snapshot.meditationMinutesRemaining > 0
                ? '${snapshot.meditationMinutesRemaining} min left'
                : 'Goal reached',
            onOpen: () => HomeActivityNavigation.openMeditation(context),
          ),
        ),
      ],
    );
  }

  static String _formatStepsRatio(int steps, int goal) {
    if (goal >= 10000) {
      final s = steps >= 1000
          ? (steps / 1000).toStringAsFixed(1)
          : '$steps';
      final g = (goal / 1000).toStringAsFixed(0);
      return '$s / $g';
    }
    return '$steps / $goal';
  }

  static String _compact(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k steps';
    return '$n steps';
  }
}

class _ActivitySnapshotCard extends StatelessWidget {
  const _ActivitySnapshotCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.badge,
    required this.onOpen,
  });

  final IconData icon;
  final String title;
  final String value;
  final String badge;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final cardBg = isDark ? const Color(0xFF141414) : Colors.white;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final titleColor =
        isDark ? Colors.white70 : const Color(0xFF6B7280);
    final valueColor = isDark ? Colors.white : const Color(0xFF111827);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: valueColor),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: titleColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: titleColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _OpenChip(isDark: isDark, onTap: onOpen),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenChip extends StatelessWidget {
  const _OpenChip({required this.isDark, required this.onTap});

  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : const Color(0xFF111827),
          ),
          child: Icon(
            Icons.north_east_rounded,
            size: 18,
            color: isDark ? Colors.white : Colors.white,
          ),
        ),
      ),
    );
  }
}