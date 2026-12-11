import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../view/helpers/home_activity_navigation.dart';
import '../../view/helpers/home_screen_theme.dart';

/// Meditation + step counter side-by-side (below carousel, above metrics).
class HomeActivityQuickAccessRow extends StatelessWidget {
  const HomeActivityQuickAccessRow({super.key});

  static const _meditationBg = Color(0xFF1A2B4A);
  static const _stepsBg = Color(0xFF3D6B8C);

  @override
  Widget build(BuildContext context) {
    final gap = 10.0;
    return Row(
      children: [
        Expanded(
          child: _QuickAccessCard(
            background: _meditationBg,
            icon: Icons.spa_rounded,
            title: 'Meditation',
            subtitle: 'Relax • Recharge • Focus',
            onTap: () => HomeActivityNavigation.openMeditation(context),
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: _QuickAccessCard(
            background: _stepsBg,
            icon: Icons.directions_walk_rounded,
            title: 'Step Counter',
            subtitle: 'Track Your Steps',
            onTap: () => HomeActivityNavigation.openSteps(context),
          ),
        ),
      ],
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({
    required this.background,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Color background;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final bg = isDark ? Color.alphaBlend(Colors.white.withValues(alpha: 0.08), background) : background;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      elevation: isDark ? 0 : 2,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 10, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.88),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withValues(alpha: 0.92),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}