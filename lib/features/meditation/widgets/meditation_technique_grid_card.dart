import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';

/// Compact technique card for a 2-column meditation grid.
class MeditationTechniqueGridCard extends StatelessWidget {
  const MeditationTechniqueGridCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.thumbnailPath,
    required this.accentColor,
    required this.isUnlocked,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String thumbnailPath;
  final Color accentColor;
  final bool isUnlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final mute = HomeScreenTheme.mutedText(context);
    final color = isUnlocked ? accentColor : mute;
    final opacity = isUnlocked ? 1.0 : 0.5;

    return Material(
      color: HomeScreenTheme.cardSurface(context),
      elevation: isDark ? 0 : 1,
      shadowColor: color.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: color.withValues(alpha: isUnlocked ? 0.22 : 0.12),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color,
                    color.withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Column(
                  children: [
                    Expanded(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Opacity(
                              opacity: opacity,
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Image.asset(
                                  thumbnailPath,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          if (!isUnlocked)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: _ProBadge(),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: HomeScreenTheme.bodyText(context),
                                height: 1.15,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!isUnlocked)
                            Icon(Icons.lock_rounded, size: 13, color: mute),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isUnlocked ? 'Start session' : 'Upgrade',
                            style: GoogleFonts.poppins(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: isUnlocked
                                  ? HomeScreenTheme.secondaryText(context)
                                  : AppColors.tealStart,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isUnlocked
                                ? Icons.play_arrow_rounded
                                : Icons.lock_outline_rounded,
                            size: 14,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.tealStart.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'PRO',
        style: GoogleFonts.poppins(
          fontSize: 8,
          fontWeight: FontWeight.w800,
          color: AppColors.white,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}